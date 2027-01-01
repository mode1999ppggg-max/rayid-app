"use strict";

const express = require("express");

const MAX_COMMENT_LENGTH = 500;
const COMMENT_COOLDOWN_MS = 3000;
const PAGE_SIZE = 20;

function httpError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

function createCommentsRouter({
  db,
  Timestamp,
  requireFirebaseAuth
}) {
  const router = express.Router();

  function getVideoRef(videoUid) {
    if (!/^[a-f0-9]{32}$/i.test(videoUid)) {
      throw httpError(400, "معرف الفيديو غير صالح");
    }

    return db.collection("reels").doc(videoUid);
  }

  function checkVideo(snapshot) {
    if (!snapshot.exists) {
      throw httpError(404, "الفيديو غير موجود");
    }

    const video = snapshot.data();

    if (
      video.status !== "published" ||
      video.visibility !== "عام"
    ) {
      throw httpError(403, "الفيديو غير متاح");
    }

    return video;
  }

  function getCount(video) {
    return Number.isSafeInteger(video.commentsCount)
      ? Math.max(0, video.commentsCount)
      : 0;
  }

  // نشر تعليق جديد
  router.post(
    "/:videoUid/comments",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const videoRef = getVideoRef(req.params.videoUid);
        const uid = req.user.uid;

        const text = typeof req.body?.text === "string"
          ? req.body.text.trim()
          : "";

        if (!text || text.length > MAX_COMMENT_LENGTH) {
          throw httpError(400, "نص التعليق غير صالح");
        }

        const commentRef = videoRef
          .collection("comments")
          .doc();

        const rateRef = db
          .collection("commentRateLimits")
          .doc(uid);

        const result = await db.runTransaction(
          async transaction => {
            const videoSnapshot =
              await transaction.get(videoRef);

            const rateSnapshot =
              await transaction.get(rateRef);

            const video = checkVideo(videoSnapshot);

            const now = Timestamp.now();

            const lastCommentAt =
              rateSnapshot.data()?.lastCommentAt
                ?.toMillis?.() || 0;

            if (
              now.toMillis() - lastCommentAt <
              COMMENT_COOLDOWN_MS
            ) {
              throw httpError(
                429,
                "انتظر قليلاً قبل نشر تعليق آخر"
              );
            }

            const comment = {
              uid,
              text,
              createdAt: now
            };

            const commentsCount = getCount(video) + 1;

            transaction.create(commentRef, comment);

            transaction.update(videoRef, {
              commentsCount
            });

            transaction.set(rateRef, {
              lastCommentAt: now
            });

            return {
              comment: {
                id: commentRef.id,
                uid,
                text,
                createdAt: now.toDate().toISOString(),
                isMine: true
              },
              commentsCount
            };
          }
        );

        return res.status(201).json({
          success: true,
          ...result
        });

      } catch (error) {
        next(error);
      }
    }
  );

  // جلب التعليقات على دفعات
  router.get(
    "/:videoUid/comments",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const videoRef = getVideoRef(req.params.videoUid);

        const videoSnapshot = await videoRef.get();
        const video = checkVideo(videoSnapshot);

        const commentsRef = videoRef.collection("comments");

        let query = commentsRef
          .orderBy("createdAt", "desc");

        const cursor = req.query.cursor;

        if (cursor !== undefined) {
          if (
            typeof cursor !== "string" ||
            !/^[a-zA-Z0-9]{20}$/.test(cursor)
          ) {
            throw httpError(400, "مؤشر التعليقات غير صالح");
          }

          const cursorSnapshot =
            await commentsRef.doc(cursor).get();

          if (!cursorSnapshot.exists) {
            throw httpError(400, "أعد تحميل التعليقات");
          }

          query = query.startAfter(cursorSnapshot);
        }

        const snapshot = await query
          .limit(PAGE_SIZE + 1)
          .get();

        const hasMore = snapshot.docs.length > PAGE_SIZE;
        const docs = snapshot.docs.slice(0, PAGE_SIZE);

        const userIds = [
          ...new Set(docs.map(doc => doc.data().uid))
        ];

        const userRefs = userIds.map(uid =>
          db.collection("users").doc(uid)
        );

        const userSnapshots = userRefs.length
          ? await db.getAll(...userRefs)
          : [];

        const users = new Map(
          userSnapshots.map(doc => [
            doc.id,
            doc.data() || {}
          ])
        );

        const comments = docs.map(doc => {
          const data = doc.data();
          const user = users.get(data.uid) || {};

          return {
            id: doc.id,
            uid: data.uid,
            text: data.text,
            username:
              user.username ||
              user.displayName ||
              user.name ||
              "مستخدم رايد",
            photoUrl: user.photoUrl || "",
            createdAt: data.createdAt
              ? data.createdAt.toDate().toISOString()
              : null,
            isMine: data.uid === req.user.uid
          };
        });

        return res.status(200).json({
          success: true,
          comments,
          commentsCount: getCount(video),
          hasMore,
          nextCursor: hasMore
            ? docs[docs.length - 1].id
            : null
        });

      } catch (error) {
        next(error);
      }
    }
  );

  // حذف التعليق بواسطة صاحبه
  router.delete(
    "/:videoUid/comments/:commentId",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const videoRef = getVideoRef(req.params.videoUid);
        const commentId = req.params.commentId;

        if (!/^[a-zA-Z0-9]{20}$/.test(commentId)) {
          throw httpError(400, "معرف التعليق غير صالح");
        }

        const commentRef = videoRef
          .collection("comments")
          .doc(commentId);

        const result = await db.runTransaction(
          async transaction => {
            const videoSnapshot =
              await transaction.get(videoRef);

            const commentSnapshot =
              await transaction.get(commentRef);

            if (!videoSnapshot.exists) {
              throw httpError(404, "الفيديو غير موجود");
            }

            if (!commentSnapshot.exists) {
              throw httpError(404, "التعليق غير موجود");
            }

            const comment = commentSnapshot.data();
            const video = videoSnapshot.data();

            if (comment.uid !== req.user.uid) {
              throw httpError(
                403,
                "لا يمكنك حذف هذا التعليق"
              );
            }

            const commentsCount = Math.max(
              0,
              getCount(video) - 1
            );

            transaction.delete(commentRef);

            transaction.update(videoRef, {
              commentsCount
            });

            return { commentsCount };
          }
        );

        return res.status(200).json({
          success: true,
          ...result
        });

      } catch (error) {
        next(error);
      }
    }
  );

  return router;
}

module.exports = createCommentsRouter;