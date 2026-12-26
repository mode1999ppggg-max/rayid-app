
"use strict";

const express = require("express");
const crypto = require("crypto");

function createFollowRouter({
  db,
  Timestamp,
  requireFirebaseAuth
}) {
  if (!db || !Timestamp || !requireFirebaseAuth) {
    throw new Error("Follow router dependencies are missing");
  }

  const router = express.Router();

  // إنشاء معرّف ثابت وفريد لعلاقة المتابعة
  function createFollowId(followerUid, followingUid) {
    return crypto
      .createHash("sha256")
      .update(JSON.stringify([followerUid, followingUid]))
      .digest("hex");
  }

  // إنشاء علاقة متابعة
  router.post("/:userId", requireFirebaseAuth, async (req, res, next) => {
    try {
      const followerUid = req.user.uid;
      const followingUid = req.params.userId;

      if (
        typeof followingUid !== "string" ||
        followingUid.length === 0 ||
        followingUid.length > 128 ||
        followingUid.includes("/")
      ) {
        return res.status(400).json({
          success: false,
          message: "معرّف الحساب غير صالح"
        });
      }

      if (followerUid === followingUid) {
        return res.status(400).json({
          success: false,
          message: "لا يمكنك متابعة حسابك"
        });
      }

      const followId = createFollowId(
        followerUid,
        followingUid
      );

      const followRef = db.collection("follows").doc(followId);
      const targetUserRef = db.collection("users").doc(followingUid);

      const result = await db.runTransaction(async (transaction) => {
        const [targetSnapshot, followSnapshot] = await Promise.all([
          transaction.get(targetUserRef),
          transaction.get(followRef)
        ]);

        if (!targetSnapshot.exists) {
          return "user-not-found";
        }

        if (followSnapshot.exists) {
          return "already-following";
        }

        transaction.create(followRef, {
          followerUid,
          followingUid,
          createdAt: Timestamp.now()
        });

        return "followed";
      });

      if (result === "user-not-found") {
        return res.status(404).json({
          success: false,
          message: "الحساب غير موجود"
        });
      }

      if (result === "already-following") {
        return res.status(409).json({
          success: false,
          message: "أنت تتابع هذا الحساب بالفعل"
        });
      }

      return res.status(201).json({
        success: true,
        following: true,
        message: "تمت المتابعة بنجاح"
      });

    } catch (error) {
      return next(error);
    }
  });

  // إلغاء علاقة المتابعة
  router.delete("/:userId", requireFirebaseAuth, async (req, res, next) => {
    try {
      const followerUid = req.user.uid;
      const followingUid = req.params.userId;

      if (
        typeof followingUid !== "string" ||
        followingUid.length === 0 ||
        followingUid.length > 128 ||
        followingUid.includes("/")
      ) {
        return res.status(400).json({
          success: false,
          message: "معرّف الحساب غير صالح"
        });
      }

      if (followerUid === followingUid) {
        return res.status(400).json({
          success: false,
          message: "معرّف الحساب غير صالح"
        });
      }

      const followId = createFollowId(
        followerUid,
        followingUid
      );

      const followRef = db.collection("follows").doc(followId);

      const result = await db.runTransaction(async (transaction) => {
        const followSnapshot = await transaction.get(followRef);

        if (!followSnapshot.exists) {
          return "not-following";
        }

        transaction.delete(followRef);

        return "unfollowed";
      });

      return res.status(200).json({
        success: true,
        following: false,
        message: result === "unfollowed"
          ? "تم إلغاء المتابعة"
          : "أنت لا تتابع هذا الحساب"
      });

    } catch (error) {
      return next(error);
    }
  });

  return router;
}

module.exports = createFollowRouter;
