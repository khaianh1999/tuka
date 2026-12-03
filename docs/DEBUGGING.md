# Debug TuKA

## Log

- Mọi lớp ghi log qua `AppLogger.tag('<Tính năng>')`: `v` (rất chi tiết), `d`, `i`, `w`, `e`.
- Mức tối thiểu đặt bằng `LOG_LEVEL` trong `config/app_config.*.json` (`verbose` ở dev, `warning` ở prod).
- Console hiển thị dạng `TuKA/<Tag>  I: nội dung`. Lọc trong Android Studio/VS Code theo `TuKA/` hoặc tên tag.
- Bản prod: `warning` thành breadcrumb Crashlytics, `error` có exception thành lỗi non-fatal.
- Ở dev, `ProviderLogger` log mọi lần provider được tạo/đổi giá trị/lỗi (tag `Riverpod`).

| Tag | Theo dõi |
| --- | --- |
| `Bootstrap`, `Firebase` | Khởi động, project đang dùng |
| `RemoteConfig` | Mỗi lần `config/app` đổi |
| `UpdateGate`, `StoreUpdater` | Vì sao bị chặn, mở Store |
| `ContentRepo` | Mỗi collection: số mục, cache hay server, thời gian |
| `PhotoLibrary`, `VideoDraft`, `Render`, `FFmpeg` | Chọn ảnh, dựng video, câu lệnh FFmpeg đầy đủ |
| `CardEditor`, `Fonts`, `CardExport` | Thiệp, nạp font, xuất ảnh |
| `Gifts`, `Purchase`, `RewardedAd` | Bấm quà, mua gói, quảng cáo |
| `Router` | Chuyển màn |

## Debug Panel

Chỉ có khi `ENABLE_DEBUG_PANEL=true`. Mở bằng **nhấn giữ logo TuKA** ở Trang chủ hoặc **chạm 7 lần dòng Phiên bản** ở Cài đặt.

- Cấu hình bản build và `config/app` đang áp dụng.
- **Kiểm tra nội dung**: mỗi collection hiện bao nhiêu mục, mục nào bị ẩn và lý do.
- **Giả lập bắt buộc cập nhật** (không sửa Firestore).
- **Xóa cache nội dung**, **Đặt lại giới thiệu**, **Thử crash** (kiểm tra Crashlytics).
- 300 dòng log gần nhất, nút **Sao chép** để gửi kèm khi báo lỗi.

## Lần build đầu tiên

Mã nguồn chưa được biên dịch trong môi trường tạo ra nó. Nếu `flutter pub get` hoặc `flutter analyze` báo lỗi:

| Lỗi | Cách xử lý |
| --- | --- |
| Không tìm thấy `ffmpeg_kit_flutter_new_min` hoặc lệch API | Kiểm tra tên/phiên bản bản fork FFmpegKit đang được duy trì trên pub.dev (dùng bản `_min` = LGPL, không dùng bản GPL). Mọi chỗ dùng FFmpeg nằm trong `features/video/data/video_renderer.dart` |
| Xung đột phiên bản package | `flutter pub upgrade --major-versions`, đọc changelog của package đổi lớn |
| `withValues` không tồn tại | Flutter < 3.27: nâng Flutter hoặc thay bằng `withOpacity` |
| `UnimplementedError: Chưa cấu hình Firebase` | Chưa chạy `flutterfire configure` (SETUP mục 3) |
| Thiếu font khi build | Chưa chạy `tool/setup.sh` |

## Lỗi thường gặp khi chạy

| Hiện tượng | Kiểm tra |
| --- | --- |
| Trang chủ trống, không có mẫu | Debug Panel > Kiểm tra nội dung. Hay gặp: `enabled` thiếu, `startAt` ở tương lai, `audience: testers` trên bản prod |
| Sửa Firestore mà app không đổi | Đã tăng `contentVersion` chưa? Log `ContentRepo` có ghi `server` không? |
| Máy bị chặn cập nhật sai | Log `UpdateGate` in phiên bản app và `minVersion`. Kiểm tra `version` trong `pubspec.yaml` (phần trước dấu +) |
| Dựng video lỗi | Log `FFmpeg` in câu lệnh đầy đủ và 40 dòng cuối. Bộ mã hóa phần cứng hỏng (vd máy ảo: `h264_mediacodec` ra file chỉ có tiếng) thì renderer tự kiểm tra bằng FFprobe và dựng lại bằng `mpeg4` |
| App tự tắt khi đang dựng (crash native, logcat có `SIGSEGV` trong `libavfilter.so`) | Thường do một kiểu chuyển cảnh xfade lỗi trong FFmpeg 8.0 (đã gặp: `slideup`). Thử lại mẫu đó với `transitions: ["fade"]` trong trường `style` để khoanh vùng, rồi bỏ kiểu lỗi khỏi `kSupportedTransitions` |
| Dựng chậm, nóng máy | Giảm `VIDEO_WIDTH/HEIGHT` trong config, giảm `maxPhotos` của mẫu trên Firestore |
| Font thiệp không đổi | Log `Fonts`: tải từ Storage lỗi? `family` trong `fonts` phải trùng `font` trong `elements` của mẫu |
| Lưu ảnh/video lỗi | Quyền thư viện ảnh; iOS cần `NSPhotoLibraryAddUsageDescription` |
| Không có quảng cáo | Bản dev dùng ID thử nghiệm; app mới trên AdMob cần vài ngày mới có quảng cáo thật |
| Không thấy gói VIP | Id gói khớp `IAP_*` chưa; iOS đã ký Paid Apps Agreement chưa; Android cần cài từ kênh thử nghiệm của Play |

## Công cụ khác

- **Firebase Emulator**: `cd firebase && firebase emulators:start` để thử rules và function không đụng dữ liệu thật.
- **Chạy lệnh FFmpeg trên máy tính**: copy dòng `ffmpeg ...` trong log tag `FFmpeg`, đổi đường dẫn ảnh, chạy để tái hiện lỗi.
- **Flutter DevTools**: tab Logging lọc theo `TuKA/`; tab Performance khi màn chọn ảnh giật.
