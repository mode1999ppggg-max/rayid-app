
"use strict";

const crypto = require("crypto");

const GOOGLE_KEYS_URL =
  "https://gstatic.com/admob/reward/verifier-keys.json";

const REWARD_POINTS = 4;
const DAILY_AD_LIMIT = 5;
const AD_REWARD_COOLDOWN_MS = 24 * 60 * 60 * 1000;

const CHALLENGE_LIFETIME_MS = 60 * 60 * 1000;
const MAX_CALLBACK_AGE_MS = 48 * 60 * 60 * 1000;
const MAX_FUTURE_SKEW_MS = 5 * 60 * 1000;
const GOOGLE_KEYS_CACHE_MS = 24 * 60 * 60 * 1000;

const CHALLENGE_RATE_WINDOW_MS = 60 * 60 * 1000;
const MAX_CHALLENGES_PER_WINDOW = 10;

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

async function getGooglePublicKeys(forceRefresh = false) {
  const now = Date.now();

  if (
    !forceRefresh &&
    cachedKeys &&
    now - cachedKeysAt < GOOGLE_KEYS_CACHE_MS
  ) {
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
    if (typeof item.base64 !== "string") continue;

    try {
      const publicKey = crypto.createPublicKey({
        key: Buffer.from(item.base64, "base64"),
        format: "der",
        type: "spki"
      });

      keys.set(String(item.keyId), publicKey);
    } catch {
      // Ignore malformed entries.
    }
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

  let signatureText;
  let keyId;

  try {
    signatureText = decodeURIComponent(
      signaturePart.substring("signature=".length)
    );

    keyId = decodeURIComponent(
      keyIdPart.substring("key_id=".length)
    );
  } catch {
    throw httpError(400, "Malformed signature parameters");
  }

  const signedContent = parts.slice(0, -2).join("&");

  if (!signedContent || !signatureText || !/^\d+$/.test(keyId)) {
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

  let keys = await getGooglePublicKeys();
  let publicKey = keys.get(keyId);

  if (!publicKey) {
    keys = await getGooglePublicKeys(true);
    publicKey = keys.get(keyId);
  }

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

  const timestampMs =
    numericValue > 100000000000000
      ? Math.floor(numericValue / 1000)
      : numericValue;

  const now = Date.now();

  if (
    !Number.isSafeInteger(timestampMs) ||
    timestampMs < now - MAX_CALLBACK_AGE_MS ||
    timestampMs > now + MAX_FUTURE_SKEW_MS
  ) {
    throw httpError(400, "Reward callback timestamp is outside allowed range");
  }

  return timestampMs;
}

async function getAdRewardStatus(db, uid) {
  if (typeof uid !== "string" || !uid.trim()) {
    throw httpError(401, "Invalid user");
  }

  const limitRef = db.collection("adRewardLimits").doc(uid);
  const snapshot = await limitRef.get();

  const now = Date.now();

  if (!snapshot.exists) {
    return {
      success: true,
      remainingAds: DAILY_AD_LIMIT,
      limit: DAILY_AD_LIMIT,
      cooldownActive: false,
      cooldownUntil: null,
      remainingSeconds: 0
    };
  }

  const data = snapshot.data();

  if (
    !Number.isSafeInteger(data.count) ||
    data.count < 0 ||
    data.count > DAILY_AD_LIMIT ||
    (data.cooldownUntil !== null &&
      data.cooldownUntil !== undefined &&
      !Number.isSafeInteger(data.cooldownUntil))
  ) {
    throw httpError(500, "Invalid ad reward limit data");
  }

  const cooldownUntil = data.cooldownUntil || null;
  const cooldownActive =
    data.count >= DAILY_AD_LIMIT &&
    cooldownUntil !== null &&
    now < cooldownUntil;

  const currentCount = cooldownActive ? DAILY_AD_LIMIT :
    (cooldownUntil && now >= cooldownUntil ? 0 : data.count);

  return {
    success: true,
    remainingAds: DAILY_AD_LIMIT - currentCount,
    limit: DAILY_AD_LIMIT,
    cooldownActive,
    cooldownUntil: cooldownActive ? cooldownUntil : null,
    remainingSeconds: cooldownActive
      ? Math.ceil((cooldownUntil - now) / 1000)
      : 0
  };
}

async function createAdRewardChallenge(db, uid) {
  if (typeof uid !== "string" || !uid.trim()) {
    throw httpError(401, "Invalid user");
  }

  const now = Date.now();

  const challengeLimitRef = db
    .collection("adRewardChallengeLimits")
    .doc(uid);

  const rewardLimitRef = db
    .collection("adRewardLimits")
    .doc(uid);

  const token = crypto.randomBytes(32).toString("hex");
  const tokenHash = sha256(token);

  const challengeRef = db
    .collection("adRewardChallenges")
    .doc(tokenHash);

  await db.runTransaction(async (transaction) => {
    const [challengeLimitDoc, rewardLimitDoc] = await Promise.all([
      transaction.get(challengeLimitRef),
      transaction.get(rewardLimitRef)
    ]);

    let windowStart = now;
    let challengeCount = 0;

    if (challengeLimitDoc.exists) {
      const data = challengeLimitDoc.data();

      windowStart = data.windowStart;
      challengeCount = data.count;

      if (
        !Number.isSafeInteger(windowStart) ||
        !Number.isSafeInteger(challengeCount) ||
        challengeCount < 0
      ) {
        throw httpError(500, "Invalid challenge limit data");
      }

      if (now - windowStart >= CHALLENGE_RATE_WINDOW_MS) {
        windowStart = now;
        challengeCount = 0;
      }
    }

    if (challengeCount >= MAX_CHALLENGES_PER_WINDOW) {
      throw httpError(429, "Too many challenge requests");
    }

    if (rewardLimitDoc.exists) {
      const rewardData = rewardLimitDoc.data();

      if (
        !Number.isSafeInteger(rewardData.count) ||
        rewardData.count < 0 ||
        rewardData.count > DAILY_AD_LIMIT
      ) {
        throw httpError(500, "Invalid ad reward limit data");
      }

      const cooldownUntil = rewardData.cooldownUntil || null;

      if (
        rewardData.count >= DAILY_AD_LIMIT &&
        cooldownUntil !== null &&
        now < cooldownUntil
      ) {
        throw httpError(429, "Ad reward cooldown active");
      }
    }

    transaction.create(challengeRef, {
      uid,
      status: "pending",
      createdAt: new Date(now),
      expiresAt: new Date(now + CHALLENGE_LIFETIME_MS)
    });

    transaction.set(challengeLimitRef, {
      windowStart,
      count: challengeCount + 1,
      updatedAt: new Date(now)
    });
  });

  return {
    success: true,
    customData: token,
    expiresInSeconds: CHALLENGE_LIFETIME_MS / 1000
  };
}

async function processAdMobSsvCallback(db, originalUrl) {
  const params = await verifyAdMobSignature(originalUrl);

  const verificationTestUserId = process.env.ADMOB_SSV_TEST_USER_ID;

  if (
    verificationTestUserId &&
    params.get("user_id") === verificationTestUserId
  ) {
    console.info(
      "RAYID AdMob SSV URL verification test accepted without credit."
    );

    return {
      success: true,
      result: "verification_test",
      credited: false
    };
  }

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

  const callbackChecks = {
    transactionIdPresent:
      typeof transactionId === "string" && transactionId.length > 0,
    transactionIdFormatValid:
      typeof transactionId === "string" &&
      /^[a-f0-9]{1,128}$/i.test(transactionId),
    customDataPresent:
      typeof customData === "string" && customData.length > 0,
    customDataFormatValid:
      typeof customData === "string" &&
      /^[a-f0-9]{64}$/.test(customData),
    rewardAmountMatches: rewardAmount === String(REWARD_POINTS),
    rewardItemMatches: rewardItem === expectedRewardItem,
    adUnitMatches: adUnit === expectedAdUnit
  };

  console.info("RAYID AdMob SSV field checks:", callbackChecks);

  if (Object.values(callbackChecks).some((value) => !value)) {
    throw httpError(400, "Invalid reward callback data");
  }

  const eventTime = normalizeGoogleTimestamp(timestamp);
  const tokenHash = sha256(customData);
  const day = new Date(eventTime).toISOString().slice(0, 10);
  const now = Date.now();

  const challengeRef = db
    .collection("adRewardChallenges")
    .doc(tokenHash);

  const claimRef = db
    .collection("adRewardClaims")
    .doc(transactionId);

  const walletTransactionRef = db
    .collection("walletTransactions")
    .doc(`admob_${transactionId}`);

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
      typeof challenge.uid !== "string"
    ) {
      return "invalid_challenge";
    }

    const challengeCreatedAt = challenge.createdAt.toMillis();
    const challengeExpiresAt = challenge.expiresAt.toMillis();

    if (
      eventTime < challengeCreatedAt - 2 * 60 * 1000 ||
      eventTime > challengeExpiresAt
    ) {
      return "expired_challenge";
    }

    const uid = challenge.uid;

    const limitRef = db.collection("adRewardLimits").doc(uid);
    const walletRef = db.collection("walletAccounts").doc(uid);

    const [limitSnapshot, walletSnapshot] = await Promise.all([
      transaction.get(limitRef),
      transaction.get(walletRef)
    ]);

    const limitData = limitSnapshot.exists
      ? limitSnapshot.data()
      : {
          count: 0,
          cooldownUntil: null,
          lastEventTime: null
        };

    let currentCount = limitData.count;
    let cooldownUntil = limitData.cooldownUntil || null;
    const lastEventTime = limitData.lastEventTime || null;

    if (
      !Number.isSafeInteger(currentCount) ||
      currentCount < 0 ||
      currentCount > DAILY_AD_LIMIT ||
      (cooldownUntil !== null &&
        !Number.isSafeInteger(cooldownUntil)) ||
      (lastEventTime !== null &&
        !Number.isSafeInteger(lastEventTime))
    ) {
      throw new Error("Invalid ad reward limit data");
    }

    function rejectReward(reason) {
      transaction.create(claimRef, {
        uid,
        transactionId,
        points: 0,
        status: "rejected",
        reason,
        createdAt: new Date(now),
        eventTime: new Date(eventTime),
        day
      });

      transaction.update(challengeRef, {
        status: "rejected",
        completedAt: new Date(now),
        transactionId
      });

      return reason;
    }

    if (
      cooldownUntil !== null &&
      now < cooldownUntil
    ) {
      return rejectReward("cooldown_active");
    }

    if (
      cooldownUntil !== null &&
      now >= cooldownUntil
    ) {
      if (eventTime < cooldownUntil) {
        return rejectReward("event_during_cooldown");
      }

      currentCount = 0;
      cooldownUntil = null;
    }

    if (
      lastEventTime !== null &&
      eventTime < lastEventTime
    ) {
      return rejectReward("out_of_order_event");
    }

    if (currentCount >= DAILY_AD_LIMIT) {
      return rejectReward("limit_reached");
    }

    const wallet = walletSnapshot.exists
      ? walletSnapshot.data()
      : {
          freePoints: 0,
          premiumPoints: 0,
          creatorEarningsCents: 0,
          earningsCurrency: "USD",
          schemaVersion: 1,
          createdAt: new Date(now)
        };

    const currentPoints = wallet.freePoints;

    if (
      !Number.isSafeInteger(currentPoints) ||
      currentPoints < 0 ||
      currentPoints > Number.MAX_SAFE_INTEGER - REWARD_POINTS ||
      !Number.isSafeInteger(wallet.premiumPoints) ||
      wallet.premiumPoints < 0 ||
      !Number.isSafeInteger(wallet.creatorEarningsCents) ||
      wallet.creatorEarningsCents < 0 ||
      wallet.earningsCurrency !== "USD" ||
      wallet.schemaVersion !== 1
    ) {
      throw new Error("Invalid wallet structure or balance");
    }

    const nextCount = currentCount + 1;

    const nextCooldownUntil =
      nextCount === DAILY_AD_LIMIT
        ? eventTime + AD_REWARD_COOLDOWN_MS
        : null;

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

    transaction.set(limitRef, {
      uid,
      count: nextCount,
      lastEventTime: eventTime,
      cooldownUntil: nextCooldownUntil,
      updatedAt: new Date(now)
    });

    if (walletSnapshot.exists) {
      transaction.update(walletRef, {
        freePoints: currentPoints + REWARD_POINTS,
        updatedAt: new Date(now)
      });
    } else {
      transaction.create(walletRef, {
        freePoints: currentPoints + REWARD_POINTS,
        premiumPoints: wallet.premiumPoints,
        creatorEarningsCents: wallet.creatorEarningsCents,
        earningsCurrency: wallet.earningsCurrency,
        schemaVersion: wallet.schemaVersion,
        createdAt: wallet.createdAt,
        updatedAt: new Date(now)
      });
    }

    transaction.create(walletTransactionRef, {
      userId: uid,
      type: "ad_reward",
      asset: "freePoints",
      amount: REWARD_POINTS,
      balanceBefore: currentPoints,
      balanceAfter: currentPoints + REWARD_POINTS,
      status: "completed",
      source: "admob",
      referenceId: transactionId,
      createdAt: new Date(now)
    });

    return "credited";
  });

  return {
    success: true,
    result,
    credited: result === "credited"
  };
}

module.exports = {
  createAdRewardChallenge,
  processAdMobSsvCallback,
  getAdRewardStatus
};
