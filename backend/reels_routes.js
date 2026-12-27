
"use strict";

const express = require("express");

const MAX_VIDEO_SIZE = 200 * 1024 * 1024; // 200 MB
const MAX_VIDEO_DURATION = 60;
const UPLOAD_LINK_LIFETIME_MS = 60 * 60 * 1000;

function httpError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

function encodeMetadata(value) {
  return Buffer.from(String(value), "utf8").toString("base64");
}

function getCloudflareConfig() {
  const accountId = process.env.CLOUDFLARE_ACCOUNT_ID;
  const apiToken = process.env.CLOUDFLARE_API_TOKEN;

  if (!accountId || !apiToken) {
    throw httpError(503, "خدمة رفع الفيديو غير مهيأة");
  }

  return { accountId, apiToken };
}

function normalizeCaption(value) {
  if (typeof value !== "string") {
    return "";
  }

  return value.trim().slice(0, 500);
}

function normalizeHashtags(value) {
  if (Array.isArray(value)) {
    return value
      .filter(item => typeof item === "string")
      .map(item => item.trim().replace(/^#/, ""))
      .filter(Boolean)
      .slice(0, 20);
  }

  if (typeof value === "string") {
    return value
      .split(/[\s,]+/)
      .map(item => item.trim().replace(/^#/, ""))
      .filter(Boolean)
      .slice(0, 20);
  }

  return [];
}

function createReelsRouter({
  db,
  Timestamp,
  requireFirebaseAuth
}) {
  if (!db || !Timestamp || !requireFirebaseAuth) {
    throw new Error("Reels router dependencies are missing");
  }

  const router = express.Router();

  // إنشاء رابط رفع مؤقت للفيديو
  router.post(
    "/create-upload",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const fileSize = req.body?.fileSize;

        if (
          !Number.isSafeInteger(fileSize) ||
          fileSize < 1 ||
          fileSize > MAX_VIDEO_SIZE
        ) {
          throw httpError(
            400,
            "حجم الفيديو غير صالح. الحد الأقصى 200 ميغابايت"
          );
        }

        const caption = normalizeCaption(req.body?.caption);
        const hashtags = normalizeHashtags(req.body?.hashtags);

        // النشر العام فقط في المرحلة الأولى.
        // الخصوصية تحتاج إعداد تشغيل روابط مشاهدة موقعة.
        const visibility = req.body?.visibility || "عام";

        if (visibility !== "عام") {
          throw httpError(
            400,
            "النشر العام متاح حالياً. خيارات الخصوصية ستُفعّل لاحقاً"
          );
        }

        const { accountId, apiToken } = getCloudflareConfig();

        const expiry = new Date(
          Date.now() + UPLOAD_LINK_LIFETIME_MS
        ).toISOString();

        const metadata = [
          `maxDurationSeconds ${encodeMetadata(MAX_VIDEO_DURATION)}`,
          `expiry ${encodeMetadata(expiry)}`
        ].join(",");

        const endpoint =
          `https://api.cloudflare.com/client/v4/accounts/` +
          `${accountId}/stream?direct_user=true`;

        let cloudflareResponse;

        try {
          cloudflareResponse = await fetch(endpoint, {
            method: "POST",
            headers: {
              Authorization: `Bearer ${apiToken}`,
              "Tus-Resumable": "1.0.0",
              "Upload-Length": String(fileSize),
              "Upload-Metadata": metadata,
              "Upload-Creator": req.user.uid.slice(0, 64)
            }
          });
        } catch {
          throw httpError(
            502,
            "تعذر الاتصال بخدمة Cloudflare"
          );
        }

        if (cloudflareResponse.status !== 201) {
  const errorText = await cloudflareResponse.text().catch(() => "");

  let errorDetails;

  try {
    const parsed = JSON.parse(errorText);

    errorDetails = {
      errors: parsed.errors ?? [],
      messages: parsed.messages ?? []
    };
  } catch {
    errorDetails = {
      body: errorText.slice(0, 1000)
    };
  }

  console.error(
    "Cloudflare TUS creation failed:",
    cloudflareResponse.status,
    errorDetails
  );

  throw httpError(
    502,
    "تعذر إنشاء رابط رفع الفيديو"
  );
        }

        const uploadUrl =
          cloudflareResponse.headers.get("Location");

        const videoUid =
          cloudflareResponse.headers.get("Stream-Media-ID");

        if (
          !uploadUrl ||
          !videoUid ||
          !/^https:\/\//i.test(uploadUrl)
        ) {
          throw httpError(
            502,
            "استجابة Cloudflare غير مكتملة"
          );
        }

        const videoRef = db
          .collection("reels")
          .doc(videoUid);

        await videoRef.create({
          videoUid,
          ownerUid: req.user.uid,
          caption,
          hashtags,
          visibility: "عام",
          fileSize,
          maxDurationSeconds: MAX_VIDEO_DURATION,
          status: "uploading",
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
          uploadExpiresAt: Timestamp.fromDate(
            new Date(expiry)
          )
        });

        return res.status(201).json({
          success: true,
          uploadUrl,
          videoUid,
          maxDurationSeconds: MAX_VIDEO_DURATION,
          expiresAt: expiry
        });
      } catch (error) {
        next(error);
      }
    }
  );

  
  // إضافة لايك للفيديو بشكل دائم
  router.post(
    "/:videoUid/like",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const videoUid = req.params.videoUid;

        if (!/^[a-f0-9]{32}$/i.test(videoUid)) {
          throw httpError(400, "معرّف الفيديو غير صالح");
        }

        const videoRef = db.collection("reels").doc(videoUid);
        const likeRef = videoRef.collection("likes").doc(req.user.uid);

        const result = await db.runTransaction(async transaction => {
          const videoSnapshot = await transaction.get(videoRef);
          const likeSnapshot = await transaction.get(likeRef);

          if (!videoSnapshot.exists) {
            throw httpError(404, "الفيديو غير موجود");
          }

          const video = videoSnapshot.data();

          if (video.status !== "published") {
            throw httpError(400, "لا يمكن الإعجاب بهذا الفيديو");
          }

          let likesCount = Number.isSafeInteger(video.likesCount)
            ? video.likesCount
            : 0;

          if (!likeSnapshot.exists) {
            likesCount += 1;

            transaction.create(likeRef, {
              uid: req.user.uid,
              createdAt: Timestamp.now()
            });

            transaction.update(videoRef, { likesCount });
          }

          return { liked: true, likesCount };
        });

        return res.status(200).json({
          success: true,
          ...result
        });
      } catch (error) {
        next(error);
      }
    }
  );

  // إلغاء اللايك
  router.delete(
    "/:videoUid/like",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const videoUid = req.params.videoUid;

        if (!/^[a-f0-9]{32}$/i.test(videoUid)) {
          throw httpError(400, "معرّف الفيديو غير صالح");
        }

        const videoRef = db.collection("reels").doc(videoUid);
        const likeRef = videoRef.collection("likes").doc(req.user.uid);

        const result = await db.runTransaction(async transaction => {
          const videoSnapshot = await transaction.get(videoRef);
          const likeSnapshot = await transaction.get(likeRef);

          if (!videoSnapshot.exists) {
            throw httpError(404, "الفيديو غير موجود");
          }

          const video = videoSnapshot.data();

          let likesCount = Number.isSafeInteger(video.likesCount)
            ? video.likesCount
            : 0;

          if (likeSnapshot.exists) {
            likesCount = Math.max(0, likesCount - 1);

            transaction.delete(likeRef);
            transaction.update(videoRef, { likesCount });
          }

          return { liked: false, likesCount };
        });

        return res.status(200).json({
          success: true,
          ...result
        });
      } catch (error) {
        next(error);
      }
    }
  );

  // فحص حالة الفيديو والتحقق من اكتمال المعالجة
  router.get(
    "/:videoUid/status",
    requireFirebaseAuth,
    async (req, res, next) => {
   try {
  console.log("REEL STATUS CHECK:", req.params.videoUid);
     const videoUid = req.params.videoUid;

        if (
          typeof videoUid !== "string" ||
          !/^[a-f0-9]{32}$/i.test(videoUid)
        ) {
          throw httpError(400, "معرّف الفيديو غير صالح");
        }

        const videoRef = db
          .collection("reels")
          .doc(videoUid);

        const snapshot = await videoRef.get();

        if (!snapshot.exists) {
          throw httpError(404, "الفيديو غير موجود");
        }

        const video = snapshot.data();

        if (video.ownerUid !== req.user.uid) {
          throw httpError(403, "ليس لديك صلاحية لهذا الفيديو");
        }

        if (video.status === "published") {
  return res.status(200).json({
    success: true,
    status: "published",
    videoUid,
    playbackUrl: video.playbackUrl,
    duration: video.duration
  });
        }
        if (video.status === "failed") {
          return res.status(200).json({
            success: true,
            status: "failed",
            videoUid
          });
        }

        const { accountId, apiToken } = getCloudflareConfig();

        const endpoint =
          `https://api.cloudflare.com/client/v4/accounts/` +
          `${accountId}/stream/${videoUid}`;

        let cloudflareResponse;

        try {
          cloudflareResponse = await fetch(endpoint, {
            method: "GET",
            headers: {
              Authorization: `Bearer ${apiToken}`
            }
          });
        } catch {
          throw httpError(
            502,
            "تعذر فحص حالة الفيديو"
          );
        }

        const result = await cloudflareResponse
          .json()
          .catch(() => null);

        if (!cloudflareResponse.ok || !result?.success) {
          throw httpError(
            502,
            "تعذر الحصول على حالة الفيديو من Cloudflare"
          );
        }

        const cloudflareVideo = result.result;

        if (cloudflareVideo?.status?.state === "error") {
          await videoRef.update({
            status: "failed",
            updatedAt: Timestamp.now()
          });

          return res.status(200).json({
            success: true,
            status: "failed",
            videoUid
          });
        }

        if (cloudflareVideo?.readyToStream === true) {
          const duration = Number(cloudflareVideo.duration);

          if (
            !Number.isFinite(duration) ||
            duration <= 0 ||
            duration > MAX_VIDEO_DURATION
          ) {
            await videoRef.update({
              status: "failed",
              updatedAt: Timestamp.now()
            });

            return res.status(200).json({
              success: true,
              status: "failed",
              message: "مدة الفيديو غير مقبولة"
            });
          }

          const playbackUrl = cloudflareVideo.playback?.hls;

if (!playbackUrl) {
  throw httpError(502, "رابط تشغيل الفيديو غير متوفر");
}
          await videoRef.update({
            status: "published",
            duration,
            playbackUrl,
            updatedAt: Timestamp.now(),
            publishedAt: Timestamp.now()
          });

          return res.status(200).json({
            success: true,
            status: "published",
            videoUid,
            playbackUrl,
            duration
          });
        }

        return res.status(200).json({
          success: true,
          status: "processing",
          videoUid
        });
      } catch (error) {
        next(error);
      }
    }
  );

    // جلب الريلز العامة المنشورة
router.get(
  "/feed",
  requireFirebaseAuth,
  async (req, res, next) => {
    const startedAt = Date.now();

    try {
      const snapshot = await db
        .collection("reels")
        .where("status", "==", "published")
        .where("visibility", "==", "عام")
        .orderBy("publishedAt", "desc")
        .limit(30)
        .get();

      const queryTime = Date.now() - startedAt;

      const likeRefs = snapshot.docs.map(doc =>
        doc.ref.collection("likes").doc(req.user.uid)
      );

      const likeSnapshots = likeRefs.length > 0
        ? await db.getAll(...likeRefs)
        : [];

      const likesTime = Date.now() - startedAt - queryTime;

      const reels = snapshot.docs.map((doc, index) => {
        const data = doc.data();

        return {
          videoUid: data.videoUid,
          ownerUid: data.ownerUid,
          caption: data.caption || "",
          hashtags: data.hashtags || [],
          playbackUrl: data.playbackUrl,
          duration: data.duration,
          likesCount: Number.isSafeInteger(data.likesCount)
            ? data.likesCount
            : 0,
          likedByMe: likeSnapshots[index].exists,
          publishedAt: data.publishedAt
            ? data.publishedAt.toDate().toISOString()
            : null
        };
      });

      console.log(
        `[REELS PERF] Feed query: ${queryTime} ms | ` +
        `Likes batch: ${likesTime} ms | ` +
        `Total: ${Date.now() - startedAt} ms | ` +
        `Count: ${reels.length}`
      );

      return res.status(200).json({
        success: true,
        reels
      });
    } catch (error) {
      console.error("[REELS FEED ERROR]", error);
      next(error);
    }
  }
);

        return res.status(200).json({
          success: true,
          reels
        });
      } catch (error) {
        next(error);
      }
    }
  );

  // جلب فيديوهات المستخدم صاحب الحساب
  router.get(
    "/my",
    requireFirebaseAuth,
    async (req, res, next) => {
      try {
        const snapshot = await db
          .collection("reels")
          .where("ownerUid", "==", req.user.uid)
          .where("status", "==", "published")
          .orderBy("publishedAt", "desc")
          .limit(60)
          .get();

        const reels = snapshot.docs.map(doc => {
          const data = doc.data();

          return {
            videoUid: data.videoUid,
            ownerUid: data.ownerUid,
            caption: data.caption || "",
            hashtags: data.hashtags || [],
            playbackUrl: data.playbackUrl,
            duration: data.duration,
            publishedAt: data.publishedAt
              ? data.publishedAt.toDate().toISOString()
              : null
          };
        });

        return res.status(200).json({
          success: true,
          reels
        });
      } catch (error) {
        next(error);
      }
    }
  );

  return router;
}

module.exports = createReelsRouter;
