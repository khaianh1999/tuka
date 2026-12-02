// ============================================================================
// Cloud Functions của TuKA
// ----------------------------------------------------------------------------
// go: GET /go/{giftId}
//   1. Đọc gifts/{giftId}; không có hoặc đang tắt -> 404.
//   2. Cộng 1 vào giftStats/{giftId}.clicks (+ theo ngày: daily.YYYY-MM-DD).
//   3. Chuyển hướng 302 sang link affiliate của sàn.
// Số liệu giftStats dùng để chào bán vị trí tài trợ cho shop mùa sau.
//
// Deploy:  cd firebase/functions && npm install && npm run deploy
// Log:     npm run logs
// ============================================================================

import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { onRequest } from "firebase-functions/v2/https";

initializeApp();
const db = getFirestore();

export const go = onRequest(
  { region: "asia-southeast1", cors: false, maxInstances: 20 },
  async (req, res) => {
    const giftId = decodeURIComponent(req.path.replace(/^\/+/, "").split("/")[0] ?? "");
    if (!giftId) {
      res.status(400).send("Thiếu giftId");
      return;
    }

    const snap = await db.collection("gifts").doc(giftId).get();
    const gift = snap.data();
    if (!snap.exists || !gift || gift.enabled !== true || typeof gift.link !== "string") {
      logger.warn("Quà không tồn tại hoặc đang tắt", { giftId });
      res.status(404).send("Sản phẩm không còn");
      return;
    }

    const day = new Date().toISOString().slice(0, 10);
    try {
      await db.collection("giftStats").doc(giftId).set(
        {
          clicks: FieldValue.increment(1),
          // set + merge: dùng object lồng nhau (khóa có dấu chấm sẽ bị hiểu là tên trường)
          daily: { [day]: FieldValue.increment(1) },
          partner: gift.partner ?? "direct",
          lastClickAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
    } catch (e) {
      // Không để lỗi thống kê chặn người dùng mua quà.
      logger.error("Ghi giftStats lỗi", { giftId, error: String(e) });
    }

    logger.info("gift redirect", { giftId, partner: gift.partner });
    res.redirect(302, gift.link);
  },
);
