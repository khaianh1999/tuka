# Cấu hình tĩnh theo môi trường

Truyền vào lúc chạy/build: `--dart-define-from-file=config/app_config.<env>.json`. Đọc trong `lib/core/config/app_config.dart`.
Giá trị cố định theo bản build; cần đổi sau khi phát hành thì đưa vào Firestore `config/app` (xem docs/FIREBASE.md).

| Khóa | Ví dụ | Ý nghĩa |
| --- | --- | --- |
| `FLAVOR` | `dev` / `prod` | Chọn project Firebase |
| `APP_NAME` | `TuKA` | Tiêu đề app |
| `LOG_LEVEL` | `verbose` … `error` | Mức log tối thiểu |
| `ENABLE_DEBUG_PANEL` | `true` | Cho mở Debug Panel |
| `IS_TESTER_BUILD` | `true` | Thấy nội dung `audience: testers` |
| `FIREBASE_REGION` | `asia-southeast1` | Vùng Cloud Functions |
| `GIFT_REDIRECT_BASE_URL` | `https://…/go` | URL function đếm lượt bấm quà; để trống = mở thẳng link |
| `ANDROID_STORE_URL`, `IOS_STORE_URL` | | Link Store dự phòng cho nút cập nhật |
| `ADMOB_REWARDED_ANDROID`, `ADMOB_REWARDED_IOS` | | Ad Unit ID quảng cáo có thưởng (dev dùng ID thử nghiệm của Google) |
| `IAP_TET_SEASON_ID`, `IAP_YEARLY_ID` | `tuka_tet_2027` | Id gói mua, phải khớp Play Console / App Store Connect |
| `VIDEO_MAX_SECONDS`, `VIDEO_WIDTH`, `VIDEO_HEIGHT` | `45`, `720`, `1280` | Thông số video |
| `CARD_EXPORT_WIDTH`, `CARD_EXPORT_HEIGHT` | `1080`, `1350` | Kích thước ảnh thiệp |

Không đặt bí mật (khóa API server, service account) ở đây: giá trị được nhúng vào app và có thể bị đọc ra. File `*.local.json` đã có trong `.gitignore` nếu cần ghi đè cục bộ.
