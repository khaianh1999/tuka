# Kiến trúc mã nguồn TuKA

## Nguyên tắc

1. **Tổ chức theo tính năng.** Mỗi tính năng là một thư mục trong `lib/features/`, chứa đủ model, dữ liệu, logic và màn hình của nó. Sửa thiệp chỉ cần mở `features/greeting_card/`.
2. **Nội dung là dữ liệu.** Mẫu, ảnh, quà, font, nhạc, theme, công tắc tính năng đều đến từ Firestore. Code chỉ biết cách hiển thị.
3. **Ảnh không rời máy.** Không có code nào upload ảnh/video người dùng.
4. **Hai loại cấu hình tách bạch.** `AppConfig` (tĩnh theo bản build, file `config/*.json`) và `RemoteAppConfig` (động, Firestore `config/app`).
5. **Mọi thứ đều có log.** Mỗi lớp có `AppLogger.tag('TênTínhNăng')`. Không dùng `print`.

## Cấu trúc thư mục

```
config/                     Cấu hình tĩnh theo môi trường (dart-define-from-file)
lib/
  main.dart                 Điểm vào -> bootstrap()
  bootstrap.dart            Khởi tạo logger, Firebase, AppInfo, prefs, quảng cáo
  app/
    app.dart                MaterialApp + UpdateGate bọc ngoài
    router.dart, routes.dart  go_router, tên đường dẫn (khớp số màn thiết kế)
    theme/                  AppColors, AppTheme (màu nhấn đổi theo dịp lễ)
  core/                     Dùng chung, KHÔNG phụ thuộc features/
    config/app_config.dart  Đọc config/*.json
    logging/                AppLogger (+ bộ đệm 300 dòng), ProviderLogger
    firebase/               Khởi tạo Firebase theo flavor, Crashlytics
    constants/              Tên collection, thư mục Storage
    utils/                  AppVersion, JsonRead, TextOverlayPainter
    widgets/                PrimaryButton, StorageImage, AsyncValueView, TukaWordmark
    errors/                 AppException (thông điệp tiếng Việt cho người dùng)
  features/
    remote_config/          Nghe config/app realtime, công tắc tính năng
    update_gate/            Bắt buộc cập nhật toàn màn hình + mở Store
    content/                ContentMeta (trường điều khiển chung), ContentFilter, ContentRepository
    occasions/              Dịp lễ & theme
    home/                   Khung 4 tab, Trang chủ, Kho mẫu, Video của tôi
    onboarding/             Giới thiệu, xin quyền ảnh
    photo_picker/           Đọc thư viện ảnh, gợi ý ảnh, màn chọn ảnh
    video/                  Mẫu video, VideoDraft, FFmpeg, dựng, xem trước, chia sẻ
    greeting_card/          Mẫu thiệp, câu đối, font, kéo thả, xuất PNG
    gifts/                  Gian hàng quà, dải gợi ý, mở link qua Cloud Function
    premium/                Gói VIP (in_app_purchase)
    ads/                    Quảng cáo có thưởng
    settings/               Cài đặt
    debug/                  Debug Panel
test/                       Unit test các quy tắc lõi
firebase/                   Rules, Cloud Functions, script quản trị, dữ liệu mẫu
tool/                       Script cài đặt
docs/                       Tài liệu
```

Trong một tính năng lớn, chia lớp như sau (bỏ lớp nào không cần):

| Thư mục | Chứa | Được import |
| --- | --- | --- |
| `domain/` | Model bất biến, quy tắc thuần Dart (dễ test) | core |
| `data/` | Đọc/ghi Firebase, thiết bị, thư viện ngoài | domain, core |
| `application/` | Notifier điều phối trạng thái | data, domain, core |
| `presentation/` | Màn hình, widget | application, domain, core |

## Luồng dữ liệu nội dung

```
Firestore config/app ──snapshots()──> remoteConfigProvider ──> contentVersionProvider
                                             │                         │
                                             ├─> UpdateGate            ▼
                                             └─> featureOnProvider   xxxProvider (FutureProvider)
                                                                       │ ContentRepository.fetchAll()
                                                                       │   cùng version -> cache offline
                                                                       │   khác version -> server
                                                                       ▼
                                                                  ContentFilter.apply()
                                                                       ▼
                                                                    Màn hình
```

Admin tăng `contentVersion` → mọi provider nội dung tự tải lại → màn hình đổi, không cần cập nhật app.

## Luồng dựng video

```
TemplateDetail ──start()──> VideoDraft ──> PhotoPicker (togglePhoto) ──> Compose (message, music)
   ──> Rendering: RenderController.start()
         1. ảnh -> file   2. TextOverlayPainter (chữ, watermark)   3. tải nhạc
         4. FfmpegCommandBuilder.build() -> FfmpegVideoRenderer.render()
   ──> Preview (lưu / xem quảng cáo / mua VIP) ──> Share
```

## Quy ước

- **Tên file** `snake_case.dart`; một màn hình một file, tên kết thúc `_screen.dart`.
- **Provider** khai báo cuối file, luôn đặt `name:` để log Riverpod dễ đọc.
- **Comment đầu file** mô tả: file làm gì, liên quan màn nào trong thiết kế, quy tắc nghiệp vụ.
- **Đọc dữ liệu Firestore** chỉ qua `JsonRead` (`m.str`, `m.integer`, `m.time`...), không ép kiểu trực tiếp.
- **Lỗi hiển thị cho người dùng** là `AppException.userMessage`; lỗi gốc chỉ vào log.
- **Chuỗi đường dẫn Firebase** chỉ ở `core/constants/firestore_paths.dart`.
- **Không gọi Firebase trong widget**; widget chỉ `ref.watch` provider.

## Thêm một tính năng mới (ví dụ: banner trang chủ)

1. Model trong `features/banners/domain/banner.dart`, implement `HasContentMeta`, đọc bằng `JsonRead`.
2. Provider trong `features/banners/data/banner_repository.dart`, copy mẫu `giftsProvider` (watch `contentVersionProvider`, `apply` bộ lọc).
3. Widget trong `features/banners/presentation/`.
4. Thêm collection vào `FirestorePaths.contentCollections`, `firestore.rules`, `docs/FIREBASE.md`, dữ liệu mẫu `firebase/seed/banners.json`.
5. Nếu có quy tắc thuần Dart, viết test trong `test/features/`.
