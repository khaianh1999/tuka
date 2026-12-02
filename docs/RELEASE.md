# Phát hành TuKA

## Đánh số phiên bản

`pubspec.yaml`: `version: MAJOR.MINOR.PATCH+BUILD`

- Phần trước `+` là phiên bản người dùng thấy và là số `UpdateGate` so với `minVersion`.
- `BUILD` tăng mỗi lần đẩy lên Store (cả hai nền tảng dùng chung).
- Sửa lỗi: tăng PATCH. Thêm tính năng: tăng MINOR.

## Build

```bash
# Android (AAB cho Google Play)
flutter build appbundle --release --flavor prod \
  --dart-define-from-file=config/app_config.prod.json \
  --obfuscate --split-debug-info=build/symbols

# iOS (trên Mac)
flutter build ipa --release \
  --dart-define-from-file=config/app_config.prod.json \
  --obfuscate --split-debug-info=build/symbols
```

Giữ thư mục `build/symbols` của từng phiên bản để đọc stack trace Crashlytics. Ký Android bằng upload key lưu trong `android/key.properties` (không commit).

## Trước khi gửi duyệt

- [ ] `config/app_config.prod.json`: ID AdMob thật, URL function prod, `ENABLE_DEBUG_PANEL=false`, `IS_TESTER_BUILD=false`
- [ ] `flutter analyze` và `flutter test` không lỗi
- [ ] Firestore prod đã có dữ liệu, `audience` của nội dung chính là `all`, link quà là link affiliate thật
- [ ] Mọi nhạc, font, hình có giấy phép ghi trong trường `license`
- [ ] Trang chính sách quyền riêng tư và điều khoản (link trong màn Gói VIP)
- [ ] Google Play: Data safety; App Store: App Privacy (không thu thập ảnh, chỉ dữ liệu chẩn đoán và quảng cáo)
- [ ] Ảnh chụp màn hình, mô tả, từ khóa tiếng Việt
- [ ] Đã thử trên ít nhất 1 Android giá rẻ và 1 iPhone đời cũ

## Google Play

- Tài khoản cá nhân tạo gần đây: phải chạy **Closed testing ít nhất 12 người trong 14 ngày** trước khi xin phát hành chính thức. Đưa build đầu tiên lên Closed testing càng sớm càng tốt.
- Lần đầu dùng Play App Signing.

## App Store

- Gửi duyệt sớm ít nhất 3 ngày trước ngày muốn ra mắt.
- Ghi chú cho người duyệt: app dựng video/thiệp trên máy, không cần tài khoản, mô tả quyền ảnh.

## Sau khi lên Store: bật bắt buộc cập nhật (nếu cần)

Xem `docs/FIREBASE.md` mục "Bắt buộc cập nhật – quy trình an toàn". Tuyệt đối chỉ nâng `minVersion` khi bản mới đã tải được trên cả hai Store.

## Tắt khẩn cấp

Lỗi hàng loạt ở một tính năng: đặt `config/app.features.<tính năng> = false`. Có hiệu lực ngay trên mọi máy đang mở app.
