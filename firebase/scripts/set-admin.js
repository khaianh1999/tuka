// ============================================================================
// Gán quyền admin (custom claim) cho một tài khoản Firebase Auth.
// Chỉ tài khoản có admin == true mới ghi được Firestore/Storage (xem rules).
//
// Cách dùng:
//   1. Firebase Console > Project settings > Service accounts > Generate key
//      -> lưu thành firebase/scripts/service-account.dev.json (KHÔNG commit).
//   2. Tạo tài khoản email trong Authentication (vd admin@tuka.vn).
//   3. node set-admin.js dev admin@tuka.vn
// ============================================================================
const { initializeApp, cert } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");

const [env, email] = process.argv.slice(2);
if (!env || !email) {
  console.error("Cách dùng: node set-admin.js <dev|prod> <email>");
  process.exit(1);
}

initializeApp({ credential: cert(require(`./service-account.${env}.json`)) });

(async () => {
  const user = await getAuth().getUserByEmail(email);
  await getAuth().setCustomUserClaims(user.uid, { admin: true });
  console.log(`Đã gán admin cho ${email} (${user.uid}) trên ${env}. Đăng xuất/đăng nhập lại để có hiệu lực.`);
})().catch((e) => {
  console.error("Lỗi:", e.message);
  process.exit(1);
});
