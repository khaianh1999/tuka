// ============================================================================
// Nạp dữ liệu mẫu mùa Tết từ firebase/seed/*.json vào Firestore.
//
//   node seed.js dev            # ghi vào tuka-dev
//   node seed.js dev --dry-run  # chỉ in ra, không ghi
//
// Mỗi file seed/<collection>.json là object { "<docId>": { ...dữ liệu } }.
// File config.json chứa document config/app.
// Ảnh/font/nhạc trong seed/storage/** được upload lên Storage đúng đường dẫn.
// Chạy lại nhiều lần an toàn (ghi đè theo docId). Sau khi nạp, script tự
// tăng contentVersion để app tải lại nội dung.
// ============================================================================
const fs = require("fs");
const path = require("path");
const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getStorage } = require("firebase-admin/storage");

const [env, flag] = process.argv.slice(2);
const dryRun = flag === "--dry-run";
if (!env) {
  console.error("Cách dùng: node seed.js <dev|prod> [--dry-run]");
  process.exit(1);
}
if (env === "prod" && !process.env.TUKA_CONFIRM_PROD) {
  console.error("Ghi prod cần đặt biến TUKA_CONFIRM_PROD=1 để tránh nhầm.");
  process.exit(1);
}

const serviceAccount = require(`./service-account.${env}.json`);
// Bucket mặc định của project mới: <projectId>.firebasestorage.app
// (project cũ có thể là <projectId>.appspot.com -> đặt STORAGE_BUCKET).
const bucketName =
  process.env.STORAGE_BUCKET || `${serviceAccount.project_id}.firebasestorage.app`;
initializeApp({ credential: cert(serviceAccount), storageBucket: bucketName });
const db = getFirestore();
const seedDir = path.join(__dirname, "..", "seed");
const storageDir = path.join(seedDir, "storage");

/** Upload mọi file trong seed/storage, giữ nguyên đường dẫn tương đối. */
async function uploadStorage() {
  if (!fs.existsSync(storageDir)) return;
  const bucket = getStorage().bucket();
  const walk = (dir) =>
    fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) =>
      e.isDirectory() ? walk(path.join(dir, e.name)) : [path.join(dir, e.name)],
    );
  for (const file of walk(storageDir)) {
    const dest = path.relative(storageDir, file).split(path.sep).join("/");
    console.log(`storage: ${dest}`);
    if (!dryRun) await bucket.upload(file, { destination: dest });
  }
}

(async () => {
  await uploadStorage();
  const files = fs.readdirSync(seedDir).filter((f) => f.endsWith(".json"));
  for (const file of files) {
    const data = JSON.parse(fs.readFileSync(path.join(seedDir, file), "utf8"));
    if (file === "config.json") {
      console.log(`config/app <- ${file}`);
      // Không ghi đè contentVersion: nếu ghi lại giá trị trong file rồi mới +1
      // thì số không đổi giữa các lần nạp và app sẽ dùng cache cũ.
      const { contentVersion, ...rest } = data;
      if (!dryRun) await db.doc("config/app").set(rest, { merge: true });
      continue;
    }
    const col = file.replace(/\.json$/, "");
    const batch = db.batch();
    for (const [id, doc] of Object.entries(data)) {
      console.log(`${col}/${id}`);
      batch.set(db.collection(col).doc(id), { ...doc, updatedAt: FieldValue.serverTimestamp() });
    }
    if (!dryRun) await batch.commit();
  }
  if (!dryRun) {
    await db.doc("config/app").set({ contentVersion: FieldValue.increment(1) }, { merge: true });
    console.log("Đã tăng contentVersion.");
  }
  console.log(dryRun ? "Dry run xong (không ghi gì)." : "Nạp dữ liệu xong.");
})().catch((e) => {
  console.error("Lỗi:", e);
  process.exit(1);
});
