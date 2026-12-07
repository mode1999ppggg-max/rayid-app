
"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("node:crypto");

const {
  createAdRewardChallenge,
  processAdMobSsvCallback
} = require("./ad_reward_service");

// Test signing key. Never use this key in production.
const KEY_ID = 123456;
const { publicKey, privateKey } = crypto.generateKeyPairSync("ec", {
  namedCurve: "prime256v1"
});

const publicKeyBase64 = publicKey
  .export({ format: "der", type: "spki" })
  .toString("base64");

const originalFetch = global.fetch;
const originalAdUnit = process.env.ADMOB_REWARDED_AD_UNIT_ID;
const originalRewardItem = process.env.ADMOB_REWARD_ITEM;

process.env.ADMOB_REWARDED_AD_UNIT_ID = "test-ad-unit";
process.env.ADMOB_REWARD_ITEM = "FreePoints";

global.fetch = async () => ({
  ok: true,
  json: async () => ({
    keys: [{
      keyId: KEY_ID,
      base64: publicKeyBase64
    }]
  })
});
function testValue(value) {
  if (value instanceof Date) {
    const milliseconds = value.getTime();
    return { toMillis: () => milliseconds };
  }

  if (Array.isArray(value)) {
    return value.map(testValue);
  }

  if (value && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [
        key,
        testValue(item)
      ])
    );
  }

  return value;
}
// Minimal Firestore test adapter.
class MemoryFirestore {
  constructor() {
    this.data = new Map();
  }

  collection(name) {
    return {
      doc: (id) => this.document(`${name}/${id}`)
    };
  }

  document(path) {
    return {
      path,

      create: async (value) => {
        if (this.data.has(path)) {
          throw new Error("Document already exists");
        }
        this.data.set(path, testValue(value));
      }
    };
  }

  async runTransaction(callback) {
    const writes = [];

    const transaction = {
      get: async (ref) => {
        const value = this.data.get(ref.path);

        return {
          exists: value !== undefined,
          data: () => value === undefined
            ? undefined
            : testValue(value)
        };
      },

      create: (ref, value) => {
        writes.push({
          type: "create",
          path: ref.path,
          value
        });
      },

      update: (ref, value) => {
        writes.push({
          type: "update",
          path: ref.path,
          value
        });
      },

      set: (ref, value) => {
        writes.push({
          type: "set",
          path: ref.path,
          value
        });
      }
    };

    const result = await callback(transaction);
    const stagedData = new Map(this.data);

    for (const write of writes) {
      if (write.type === "create") {
        if (stagedData.has(write.path)) {
          throw new Error("Document already exists");
        }

        stagedData.set(
          write.path,
          testValue(write.value)
        );
      }

      if (write.type === "update") {
        const current = stagedData.get(write.path);

        if (!current) {
          throw new Error("Document does not exist");
        }

        stagedData.set(
          write.path,
          testValue({ ...current, ...write.value })
        );
      }

      if (write.type === "set") {
        stagedData.set(
          write.path,
          testValue(write.value)
        );
      }
    }

    this.data = stagedData;

    return result;
  }  
    
  }
function makeTimestamp() {
  return String(Date.now());
}

function makeSignedUrl(values) {
  const query = new URLSearchParams(values).toString();

  const signature = crypto.sign(
    "sha256",
    Buffer.from(query, "utf8"),
    {
      key: privateKey,
      dsaEncoding: "der"
    }
  ).toString("base64url");

  return `/admob/callback?${query}&signature=${encodeURIComponent(signature)}&key_id=${KEY_ID}`;
}

async function makeChallenge(db, uid = "test-user") {
  return createAdRewardChallenge(db, uid);
}

function makeCallback(customData, transactionId) {
  return makeSignedUrl({
    transaction_id: transactionId,
    custom_data: customData,
    reward_amount: "4",
    reward_item: "FreePoints",
    timestamp: makeTimestamp(),
    ad_unit: "test-ad-unit"
  });
}

test("creates a valid reward challenge", async () => {
  const db = new MemoryFirestore();

  const result = await makeChallenge(db);

  assert.equal(result.success, true);
  assert.match(result.customData, /^[a-f0-9]{64}$/);
  assert.equal(result.expiresInSeconds, 3600);
  assert.equal(db.data.size, 2);
});

test("rejects an empty user ID", async () => {
  const db = new MemoryFirestore();

  await assert.rejects(
    () => createAdRewardChallenge(db, ""),
    { status: 401 }
  );
});

test("accepts a valid Google-style signed callback", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  const result = await processAdMobSsvCallback(
    db,
    makeCallback(challenge.customData, "a001")
  );

  assert.equal(result.success, true);
  assert.equal(result.result, "credited");
});

test("adds exactly four free points", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  await processAdMobSsvCallback(
    db,
    makeCallback(challenge.customData, "a002")
  );

  const wallet = db.data.get("walletAccounts/test-user");

  assert.equal(wallet.freePoints, 4);
  assert.equal(wallet.premiumPoints, 0);
});

test("rejects a forged signature", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  const url = makeCallback(
    challenge.customData,
    "a003"
  );

  const forgedUrl = url.replace(
    "reward_amount=4",
    "reward_amount=400"
  );

  await assert.rejects(
    () => processAdMobSsvCallback(db, forgedUrl),
    { status: 400 }
  );

  assert.equal(db.data.has("walletAccounts/test-user"), false);
});

test("does not credit the same transaction twice", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  const url = makeCallback(
    challenge.customData,
    "a004"
  );

  const first = await processAdMobSsvCallback(db, url);
  const second = await processAdMobSsvCallback(db, url);

  assert.equal(first.result, "credited");
  assert.equal(second.result, "duplicate");

  const wallet = db.data.get("walletAccounts/test-user");
  assert.equal(wallet.freePoints, 4);
});

test("rejects a callback with an invalid challenge", async () => {
  const db = new MemoryFirestore();

  const fakeToken = crypto.randomBytes(32).toString("hex");

  const url = makeCallback(fakeToken, "a005");

  const result = await processAdMobSsvCallback(db, url);

  assert.equal(result.result, "invalid_challenge");
  assert.equal(db.data.has("walletAccounts/test-user"), false);
});


test("enforces five ads and a 24-hour cooldown", async () => {
  const db = new MemoryFirestore();

  const realDateNow = Date.now;
  let fakeNow = realDateNow();

  Date.now = () => fakeNow;

  try {
    for (let i = 1; i <= 5; i++) {
      const challenge = await makeChallenge(db);

      const result = await processAdMobSsvCallback(
        db,
        makeCallback(challenge.customData, `d${i}`)
      );

      assert.equal(result.result, "credited");
    }

    const wallet = db.data.get("walletAccounts/test-user");
    const limit = db.data.get("adRewardLimits/test-user");

    assert.equal(wallet.freePoints, 20);
    assert.equal(limit.count, 5);
    assert.equal(
      limit.cooldownUntil,
      fakeNow + 24 * 60 * 60 * 1000
    );

    await assert.rejects(
      () => makeChallenge(db),
      {
        status: 429,
        message: "Ad reward cooldown active"
      }
    );

    // تقديم الوقت 24 ساعة بالضبط
    fakeNow += 24 * 60 * 60 * 1000;

    const newChallenge = await makeChallenge(db);

    const newResult = await processAdMobSsvCallback(
      db,
      makeCallback(newChallenge.customData, "d6")
    );

    assert.equal(newResult.result, "credited");

    const updatedWallet = db.data.get("walletAccounts/test-user");
    const updatedLimit = db.data.get("adRewardLimits/test-user");

    assert.equal(updatedWallet.freePoints, 24);
    assert.equal(updatedLimit.count, 1);
    assert.equal(updatedLimit.cooldownUntil, null);
  } finally {
    Date.now = realDateNow;
  }
});

test("rejects a callback with an incorrect reward amount", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  const url = makeSignedUrl({
    transaction_id: "a006",
    custom_data: challenge.customData,
    reward_amount: "5",
    reward_item: "FreePoints",
    timestamp: makeTimestamp(),
    ad_unit: "test-ad-unit"
  });

  await assert.rejects(
    () => processAdMobSsvCallback(db, url),
    { status: 400 }
  );

  assert.equal(db.data.has("walletAccounts/test-user"), false);
});

test("rejects duplicate callback parameters", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  const url = makeCallback(
    challenge.customData,
    "a007"
  );

  const duplicateUrl = url.replace(
    "reward_amount=4",
    "reward_amount=4&reward_amount=4"
  );

  await assert.rejects(
    () => processAdMobSsvCallback(db, duplicateUrl),
    { status: 400 }
  );
});

test("rejects an invalid wallet structure", async () => {
  const db = new MemoryFirestore();
  const challenge = await makeChallenge(db);

  db.data.set("walletAccounts/test-user", {
    freePoints: -10,
    premiumPoints: 0,
    creatorEarningsCents: 0,
    earningsCurrency: "USD",
    schemaVersion: 1
  });

  await assert.rejects(
    () => processAdMobSsvCallback(
      db,
      makeCallback(challenge.customData, "a008")
    ),
    /Invalid wallet structure/
  );
});

test.after(() => {
  global.fetch = originalFetch;

  if (originalAdUnit === undefined) {
    delete process.env.ADMOB_REWARDED_AD_UNIT_ID;
  } else {
    process.env.ADMOB_REWARDED_AD_UNIT_ID = originalAdUnit;
  }

  if (originalRewardItem === undefined) {
    delete process.env.ADMOB_REWARD_ITEM;
  } else {
    process.env.ADMOB_REWARD_ITEM = originalRewardItem;
  }
});

