
"use strict";

const crypto = require("crypto");

const GOOGLE_KEYS_URL =
  "https://gstatic.com/admob/reward/verifier-keys.json";

const REWARD_POINTS = 4;
const DAILY_AD_LIMIT = 5;
const CHALLENGE_LIFETIME_MS = 60 * 60 * 1000;
const MAX_CALLBACK_AGE_MS = 48 * 60 * 60 * 1000;
const MAX_FUTURE_SKEW_MS = 5 * 60 * 1000;

let cachedKeys = null;
let cachedKeysAt = 0;

function sha256(value) {
  return crypto.createHash("sha256").update(value).digest("hex");
}

function httpError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

async function getGooglePublicKeys() {
  const now = Date.now();

  if (cachedKeys && now - cachedKeysAt < 24 * 60 * 60 * 1000) {
    return cachedKeys;
  }

  const response = await fetch(GOOGLE_KEYS_URL, {
    signal: AbortSignal.timeout(5000)
  });

  if (!response.ok) {
    throw new Error("Unable to fetch Google verification keys");
  }

  const data = await response.json();

  if (!Array.isArray(data.keys) || data.keys.length === 0) {
    throw new Error("Google verification keys are invalid");
  }

  const keys = new Map();

  for (const item of data.keys) {
    if (!Number.isSafeInteger(item.keyId)) continue;

    let publicKey;

    if (typeof item.pem === "string") {
      publicKey = crypto.createPublicKey(item.pem);
    } else if (typeof item.base64 === "string") {
      publicKey = crypto.createPublicKey({
        key: Buffer.from(item.base64, "base64"),
        format: "der",
        type: "spki"
      });
    } else {
      continue;
    }

    keys.set(String(item.keyId), publicKey);
  }

  if (keys.size === 0) {
    throw new Error("No valid Google public keys found");
  }

  cachedKeys = keys;
  cachedKeysAt = now;

  return keys;
}

async function verifyAdMobSignature(originalUrl) {
  if (typeof originalUrl !== "string") {
    throw httpError(400, "Invalid callback URL");
  }

  const queryIndex = originalUrl.indexOf("?");

  if (queryIndex === -1) {
    throw httpError(400, "Missing callback parameters");
  }

  const rawQuery = originalUrl.substring(queryIndex + 1);
  const parts = rawQuery.split("&");

  if (parts.length < 3) {
    throw httpError(400, "Invalid callback parameters");
  }

  const signaturePart = parts[parts.length - 2];
  const keyIdPart = parts[parts.length - 1];

  if (
    !signaturePart.startsWith("signature=") ||
    !keyIdPart.startsWith("key_id=")
  ) {
    throw httpError(400, "Invalid signature parameters");
  }

  const signatureText = decodeURIComponent(
    signaturePart.substring("signature=".length)
  );

  const keyId = decodeURIComponent(
    keyIdPart.substring("key_id=".length)
  );

  const signedContent = parts.slice(0, -2).join("&");

  if (
    !signedContent ||
    !signatureText ||
    !/^\d+$/.test(keyId)
  ) {
    throw httpError(400, "Incomplete signature");
  }

  const params = new URLSearchParams(rawQuery);

  const names = new Set();

  for (const [name] of params) {
    if (names.has(name)) {
      throw httpError(400, "Duplicate callback parameter");
    }

    names.add(name);
  }

  const keys = await getGooglePublicKeys();
  const publicKey = keys.get(keyId);

  if (!publicKey) {
    throw httpError(400, "Unknown Google signing key");
  }

  const signature = Buffer.from(signatureText, "base64url");

  const valid = crypto.verify(
    "sha256",
    Buffer.from(signedContent, "utf8"),
    {
      key: publicKey,
      dsaEncoding: "der"
    },
    signature
  );

  if (!valid) {
    throw httpError(400, "Invalid Google signature");
  }

  return params;
}

function normalizeGoogleTimestamp(value) {
  if (typeof value !== "string" || !/^\d+$/.test(value)) {
    throw httpError(400, "Invalid reward timestamp");
  }

  const numericValue = Number(value);

  if (!Number.isSafeInteger(numericValue)) {
    throw httpError(400, "Invalid reward timestamp");
  }

  // يدعم قيمة milliseconds ومقياس المثال الكبير في وثائق Google.
  const timestampMs =
    numericValue > 100000000000000
      ? Math.floor(numericValue / 1000)
      : numericValue;

  if (!Number.isSafeInteger(timestampMs)) {
    throw httpError(400, "Invalid reward timestamp");
  }

  const now = Date.now();

  if (
    timestampMs < now - MAX_CALLBACK_AGE_MS ||
    timestampMs > now + MAX_FUTURE_SKEW_MS
  ) {
    throw httpError(400, "Reward callback timestamp is outside allowed range");
  }

  return timestampMs;
}

async function createAdRewardChallenge(db, uid) {
  if (typeof uid !== "string" || !uid.trim()) {
    throw httpError(401, "Invalid user");
  }

  const token = crypto.randomBytes(32).toString("hex");
  const tokenHash = sha256(token);

  const challengeRef = db
    .collection("adRewardChallenges")
    .doc(tokenHash);

  const now = Date.now();

  await challengeRef.create({
    uid,
    status: "pending",
    createdAt: new Date(now),
    expiresAt: new Date(now + CHALLENGE_LIFETIME_MS)
  });

  return {
    success: true,
    customData: token,
    expiresInSeconds: CHALLENGE_LIFETIME_MS / 1000
  };
}

async function processAdMobSsvCallback(db, originalUrl) {
  const params = await verifyAdMobSignature(originalUrl);

  const transactionId = params.get("transaction_id");
  const customData = params.get("custom_data");
  const rewardAmount = params.get("reward_amount");
  const rewardItem = params.get("reward_item");
  const timestamp = params.get("timestamp");
  const adUnit = params.get("ad_unit");

  const expectedAdUnit = process.env.ADMOB_REWARDED_AD_UNIT_ID;
  const expectedRewardItem =
    process.env.ADMOB_REWARD_ITEM || "free_points";

  if (!expectedAdUnit) {
    throw new Error("Missing ADMOB_REWARDED_AD_UNIT_ID");
  }

  if (
    !transactionId ||
    !/^[a-f0-9]{32,128}$/i.test(transactionId) ||
    !customData ||
    !/^[a-f0-9]{64}$/.test(customData) ||
    rewardAmount !== String(REWARD_POINTS) ||
    rewardItem !== expectedRewardItem ||
    adUnit !== expectedAdUnit
  ) {
    throw httpError(400, "Invalid reward callback data");
  }

  const eventTime = normalizeGoogleTimestamp(timestamp);
  const tokenHash = sha256(customData);

  const challengeRef = db
    .collection("adRewardChallenges")
    .doc(tokenHash);

  const claimRef = db
    .collection("adRewardClaims")
    .doc(transactionId);

  const day = new Date(eventTime).toISOString().slice(0, 10);
  const now = Date.now();

  const result = await db.runTransaction(async (transaction) => {
    const claimSnapshot = await transaction.get(claimRef);

    if (claimSnapshot.exists) {
      return "duplicate";
    }

    const challengeSnapshot = await transaction.get(challengeRef);

    if (!challengeSnapshot.exists) {
      return "invalid_challenge";
    }

    const challenge = challengeSnapshot.data();

    if (
      challenge.status !== "pending" ||
      !challenge.expiresAt ||
      !challenge.createdAt ||
      typeof challenge.uid !== "string" ||
      challenge.expiresAt.toMillis() <= now ||
      eventTime < challenge.createdAt.toMillis() - 2 * 60 * 1000 ||
      eventTime > challenge.expiresAt.toMillis()
    ) {
      return "expired_challenge";
    }

    const uid = challenge.uid;

    const dailyRef = db
      .collection("adRewardDaily")
      .doc(`${uid}_${day}`);

    const walletRef = db
      .collection("walletAccounts")
      .doc(uid);

    const [dailySnapshot, walletSnapshot] = await Promise.all([
      transaction.get(dailyRef),
      transaction.get(walletRef)
    ]);

    const dailyData = dailySnapshot.exists
      ? dailySnapshot.data()
      : {};

    const currentCount = dailySnapshot.exists
      ? dailyData.count
      : 0;

    if (
      !Number.isSafeInteger(currentCount) ||
      currentCount < 0 ||
      currentCount > DAILY_AD_LIMIT
    ) {
      throw new Error("Invalid daily reward counter");
    }

    if (currentCount >= DAILY_AD_LIMIT) {
      transaction.create(claimRef, {
        uid,
        transactionId,
        points: 0,
        status: "rejected",
        reason: "daily_limit",
        createdAt: new Date(now),
        day
      });

      transaction.update(challengeRef, {
        status: "rejected",
        completedAt: new Date(now),
        transactionId
      });

      return "daily_limit";
    }

    let wallet;

    if (walletSnapshot.exists) {
      wallet = walletSnapshot.data();
    } else {
      wallet = {
        freePoints: 0,
        premiumPoints: 0,
        creatorEarningsCents: 0,
        earningsCurrency: "USD",
        schemaVersion: 1,
        createdAt: new Date(now)
      };
    }

    const currentPoints = wallet.freePoints;

    if (
      !Number.isSafeInteger(currentPoints) ||
      currentPoints < 0 ||
      currentPoints > Number.MAX_SAFE_INTEGER - REWARD_POINTS
    ) {
      throw new Error("Invalid wallet balance");
    }

    if (
      !Number.isSafeInteger(wallet.premiumPoints) ||
      wallet.premiumPoints < 0 ||
      !Number.isSafeInteger(wallet.creatorEarningsCents) ||
      wallet.creatorEarningsCents < 0 ||
      wallet.earningsCurrency !== "USD" ||
      wallet.schemaVersion !== 1
    ) {
      throw new Error("Invalid wallet structure");
    }

    transaction.create(claimRef, {
      uid,
      transactionId,
      points: REWARD_POINTS,
      status: "credited",
      rewardItem,
      adUnit,
      createdAt: new Date(now),
      eventTime: new Date(eventTime),
      day
    });

    transaction.update(challengeRef, {
      status: "completed",
      completedAt: new Date(now),
      transactionId
    });

    transaction.set(dailyRef, {
      uid,
      day,
      count: currentCount + 1,
      updatedAt: new Date(now)
    });

    transaction.set(
      walletRef,
      {
        freePoints: currentPoints + REWARD_POINTS,
        updatedAt: new Date(now)
      },
      { merge: true }
    );

    return "credited";
  });

  return {
    success: true,
    result
  };
}

module.exports = {
  createAdRewardChallenge,
  processAdMobSsvCallback
};
