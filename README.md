# TuKA

Video kỷ niệm và thiệp chúc mừng theo dịp lễ Việt, làm trong 1 phút. Ảnh không rời khỏi máy.
Flutter (Android + iOS) · Firebase (Firestore, Storage, Functions, Analytics, Crashlytics) · Riverpod · go_router.

## Chạy nhanh

```bash
bash tool/setup.sh                 # Windows: powershell -ExecutionPolicy Bypass -File tool\setup.ps1
# làm tiếp docs/SETUP.md mục 3–5 (Firebase, quyền native)
flutter run --dart-define-from-file=config/app_config.dev.json
```

## Tài liệu

| File | Nội dung |
| --- | --- |
| [docs/SETUP.md](docs/SETUP.md) | Cài đặt từ đầu: Flutter, Firebase dev/prod, quyền Android/iOS, AdMob, gói mua |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Cấu trúc thư mục, luồng dữ liệu, quy ước code, cách thêm tính năng |
| [docs/FIREBASE.md](docs/FIREBASE.md) | Dữ liệu Firestore/Storage, rules, quy trình thêm nội dung, bắt buộc cập nhật |
| [docs/DEBUGGING.md](docs/DEBUGGING.md) | Log, Debug Panel, lỗi thường gặp và cách xử lý |
| [docs/RELEASE.md](docs/RELEASE.md) | Build, đánh số phiên bản, đưa lên Store, quy trình bắt buộc cập nhật |

## Lệnh hay dùng

```bash
flutter analyze --no-fatal-infos                             # lint (analysis_options.yaml)
flutter test                                                 # unit test các quy tắc lõi
flutter run --dart-define-from-file=config/app_config.dev.json
flutter build appbundle --flavor prod --dart-define-from-file=config/app_config.prod.json
flutter build ipa --dart-define-from-file=config/app_config.prod.json
cd firebase/scripts && node seed.js dev                      # nạp dữ liệu mẫu mùa Tết
```

## Trạng thái

Bộ khung này được viết trong môi trường không có Flutter SDK nên **chưa được biên dịch**.
Lần đầu chạy `flutter analyze` có thể còn vài lỗi nhỏ về phiên bản package; xem `docs/DEBUGGING.md` mục "Lần build đầu tiên".
