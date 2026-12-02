# Cài đặt dự án TuKA từ đầu

Làm theo thứ tự. Mỗi mục có lệnh kiểm tra ở cuối.

## 1. Công cụ cần có

| Công cụ | Phiên bản | Ghi chú |
| --- | --- | --- |
| Flutter | 3.27 trở lên | `flutter --version` |
| Xcode | 16 trở lên | Chỉ trên Mac, bắt buộc để build iOS |
| Android Studio | bản mới | Android SDK 35, JDK 17 |
| Node.js | 20 | Cho Cloud Functions và script quản trị |
| Firebase CLI | mới nhất | `npm i -g firebase-tools` rồi `firebase login` |
| FlutterFire CLI | mới nhất | `dart pub global activate flutterfire_cli` |

Không có Mac: vẫn làm được toàn bộ phần Android trên Windows. iOS cần mượn/thuê Mac hoặc dùng dịch vụ build đám mây (Codemagic).

## 2. Khởi tạo dự án

```bash
bash tool/setup.sh            # Windows: powershell -ExecutionPolicy Bypass -File tool\setup.ps1
```

Script sinh `android/`, `ios/` (không ghi đè `lib/`, `pubspec.yaml`), tải font OFL vào `assets/fonts/`
và font thiệp vào `firebase/seed/storage/fonts/`, rồi chạy `flutter pub get`.

## 3. Firebase: hai môi trường

| | Dev | Prod |
| --- | --- | --- |
| Project | `tuka-dev` | `tuka-prod` |
| Android package | `vn.tuka.app.dev` | `vn.tuka.app` |
| iOS bundle | `vn.tuka.app` | `vn.tuka.app` |
| File cấu hình app | `config/app_config.dev.json` | `config/app_config.prod.json` |

1. Tạo 2 project trên console.firebase.google.com, vùng **asia-southeast1**. Bật Firestore (Native mode), Storage, Analytics, Crashlytics. Functions cần gói Blaze (trả theo dùng, có hạn mức miễn phí).
2. Sinh file cấu hình Dart cho từng môi trường:

```bash
flutterfire configure --project=tuka-dev \
  --out=lib/core/firebase/firebase_options_dev.dart \
  --android-package-name=vn.tuka.app.dev --ios-bundle-id=vn.tuka.app
flutterfire configure --project=tuka-prod \
  --out=lib/core/firebase/firebase_options_prod.dart \
  --android-package-name=vn.tuka.app --ios-bundle-id=vn.tuka.app
```

3. Trong mỗi file vừa sinh, đổi tên class `DefaultFirebaseOptions` thành `DevFirebaseOptions` / `ProdFirebaseOptions`.
4. Đẩy rules, function và dữ liệu mẫu:

```bash
cd firebase
firebase use dev
firebase deploy --only firestore:rules,storage
cd functions && npm install && npm run deploy && cd ..
cd scripts && npm install
#   tải service account: Console > Project settings > Service accounts > Generate new private key
#   lưu thành firebase/scripts/service-account.dev.json (đã có trong .gitignore)
node seed.js dev --dry-run     # xem trước
node seed.js dev               # nạp Firestore + upload ảnh/font mẫu lên Storage
node set-admin.js dev <email-admin-của-bạn>
```

5. Copy URL của function `go` (in ra sau khi deploy) vào `GIFT_REDIRECT_BASE_URL` trong `config/app_config.dev.json`.

## 4. Flavor Android (dev/prod)

Thêm vào `android/app/build.gradle` (hoặc `build.gradle.kts`) trong khối `android { }`:

```groovy
flavorDimensions += "env"
productFlavors {
    create("dev") { dimension = "env"; applicationIdSuffix = ".dev"; resValue("string", "app_name", "TuKA Dev") }
    create("prod") { dimension = "env"; resValue("string", "app_name", "TuKA") }
}
defaultConfig { minSdk = 24 }   // FFmpeg cần tối thiểu 24
```

Chạy: `flutter run --flavor dev --dart-define-from-file=config/app_config.dev.json`.

## 5. Quyền và khóa native

**Android – `android/app/src/main/AndroidManifest.xml`**

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
<uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>
<application android:label="@string/app_name" ...>
    <!-- AdMob App ID (KHÁC Ad Unit ID). Dev dùng ID thử nghiệm của Google: -->
    <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID"
               android:value="ca-app-pub-3940256099942544~3347511713"/>
</application>
```

**iOS – `ios/Runner/Info.plist`**

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>TuKA cần xem ảnh để gợi ý khoảnh khắc đẹp nhất năm. Ảnh không rời khỏi máy.</string>
<key>NSPhotoLibraryAddUsageDescription</key>
<string>TuKA lưu video và thiệp bạn vừa làm vào Thư viện ảnh.</string>
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-3940256099942544~1458002511</string>
<key>PHPhotoLibraryPreventAutomaticLimitedAccessAlert</key>
<true/>
```

Đặt `platform :ios, '15.0'` trong `ios/Podfile`, rồi `cd ios && pod install`.

## 6. Gói mua trong app

Tạo 2 sản phẩm **trả một lần (non-consumable)** với id khớp `IAP_TET_SEASON_ID` và `IAP_YEARLY_ID`:
- Google Play Console > Monetize > In-app products.
- App Store Connect > In-App Purchases. Phải ký Paid Apps Agreement và khai thuế/ngân hàng trước.

## 7. Kiểm tra

```bash
flutter analyze --no-fatal-infos
flutter test
flutter run --flavor dev --dart-define-from-file=config/app_config.dev.json
```

Mở app → nhấn giữ logo TuKA → Debug Panel: phần "Kiểm tra nội dung" phải liệt kê dữ liệu mẫu vừa nạp.
