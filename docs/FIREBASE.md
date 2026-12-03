# Firebase: dữ liệu và vận hành

## Document điều khiển `config/app`

| Trường | Kiểu | Ý nghĩa |
| --- | --- | --- |
| `contentVersion` | số | Tăng 1 sau mỗi lần sửa nội dung → app tải lại toàn bộ collection |
| `activeOccasion` | chuỗi | Ép một dịp lễ chạy (phải đang trong khung ngày). **Để trống = tự động theo ngày** (khuyên dùng) |
| `forceUpdate.enabled` | bool | Bật bắt buộc cập nhật |
| `forceUpdate.android.minVersion` / `ios.minVersion` | chuỗi | App nhỏ hơn bị chặn toàn màn hình |
| `forceUpdate.<platform>.storeUrl` | chuỗi | Link Store khi bấm "Cập nhật ngay" |
| `forceUpdate.title`, `message` | chuỗi | Câu chữ trên màn chặn |
| `softUpdate.latestVersion` | chuỗi | Hiện "Có bản mới" ở Cài đặt (không chặn) |
| `features.giftShop` / `rewardedAd` / `interstitialAd` / `greetingCards` / `videoExport` | bool | Công tắc tắt nhanh tính năng lỗi |

Thiếu trường nào app vẫn chạy: không chặn, mọi tính năng bật.

## Trang chủ tự đổi theo dịp lễ

Không cần sửa tay khi sang dịp mới. Mỗi lần mở app:

1. Lọc `occasions` theo `enabled`, `startAt`/`endAt`, `audience`... (như mọi nội dung).
2. Nếu `config/app.activeOccasion` có giá trị **và** dịp đó đang trong khung ngày → dùng dịp đó.
3. Không thì lấy dịp có `priority` cao nhất trong số đang hiện. Dịp `sinh-nhat` không có ngày, `priority: 1`,
   nên hiện khi không có dịp nào khác (khoảng trống giữa các mùa lễ).
4. Dịp đang chạy quyết định: ảnh nền, nhãn, tiêu đề, đếm ngược, màu nhấn, chữ trên nút ("Tạo video Tết"),
   tiêu đề tab Quà (`giftTitle`), và **chỉ hiện** mẫu video / thiệp / quà / câu đối / lời chúc có `occasion`
   trùng dịp đó (mục không có `occasion` = quanh năm, luôn hiện).

Khung ngày chồng nhau là bình thường (vd Tết 1/11–16/2 và Giáng sinh 15/12–27/12): dịp `priority` cao hơn thắng,
hết khung thì tự quay về dịp kia. Ví dụ lịch đã cấu hình trong dữ liệu mẫu:

| Dịp | Khung hiện | priority |
| --- | --- | --- |
| `giang-sinh-2026` | 15/12 – 27/12/2026 | 20 |
| `tet-2027` | 1/11/2026 – 16/2/2027 | 10 |
| `valentine-2027` | 8/2 – 15/2/2027 | 20 |
| `phu-nu-8-3-2027` | 1/3 – 9/3/2027 | 20 |
| `tot-nghiep-2027` | 15/5 – 1/7/2027 | 15 |
| `khai-giang-2027` | 20/8 – 6/9/2027 | 15 |
| `trung-thu-2027` | 1/9 – 16/9/2027 | 10 |
| `phu-nu-20-10-2027` | 13/10 – 21/10/2027 | 20 |
| `nha-giao-20-11-2027` | 1/11 – 21/11/2027 | 20 |
| `sinh-nhat` | quanh năm | 1 |

Năm sau: nhân bản document dịp lễ (vd `tet-2028`), đổi ngày + ảnh, gắn `occasion` cho mẫu mới. Không cần phát hành app.
Xem trước một dịp chưa tới: bản dev → **Debug Panel > Giả lập ngày**.

Trường riêng của `occasions`: `name`, `shortName` (ghép vào nút: "Tạo video {shortName}"), `eyebrow`, `headline`,
`headlineAccent` (đoạn in nghiêng màu nhấn), `countdownTo`, `countdownLabel`, `heroImage`, `giftTitle`,
`colors.accent`, `colors.background`.

## Trường chung của mọi document nội dung

| Trường | Mặc định khi thiếu | Ý nghĩa |
| --- | --- | --- |
| `enabled` | **false** (ẩn) | Phải đặt `true` thì mới hiện |
| `startAt`, `endAt` | không giới hạn | `"2027-01-08"` hoặc Timestamp |
| `priority` | 0 | Số lớn hiện trước |
| `platforms` | cả hai | `["android","ios"]` |
| `minAppVersion` | 0.0.0 | Mẫu mới cần app mới thì đặt ở đây để app cũ không crash |
| `audience` | `all` | `testers`: chỉ bản thử nghiệm (IS_TESTER_BUILD) thấy |
| `occasion` | – | id dịp lễ |

Lý do một mục bị ẩn xem ở **Debug Panel > Kiểm tra nội dung**.

## Collection

| Collection | Model trong code | Dữ liệu mẫu |
| --- | --- | --- |
| `occasions` | `features/occasions/occasion.dart` | `firebase/seed/occasions.json` |
| `videoTemplates` | `features/video/domain/video_models.dart` | `videoTemplates.json` |
| `musicTracks` | như trên | `musicTracks.json` |
| `greetingTemplates` | `features/greeting_card/domain/greeting_models.dart` | `greetingTemplates.json` |
| `couplets` | như trên | `couplets.json` |
| `fonts` | như trên | `fonts.json` (font thư pháp tải từ Storage, đều có dấu tiếng Việt) |
| `wishes` | như trên (`WishSuggestion`) | `wishes.json`: gợi ý chữ chính (`slot: "title"`) và lời chúc (`slot: "wish"`) theo dịp |
| `giftCategories`, `gifts` | `features/gifts/domain/gift.dart` | `giftCategories.json`, `gifts.json` |

Quà cấu hình hoàn toàn trên Firestore, không cần phát hành app:

| Trường | Ví dụ | Ý nghĩa |
| --- | --- | --- |
| `name`, `shop` | `"Hộp quà Tết đỏ"`, `"Shop ABC"` | Tên món, tên shop |
| `image` | `"gifts/hop-qua.jpg"` hoặc `"https://..."` | Ảnh: đường dẫn Storage **hoặc** link ảnh của sàn |
| `price` | `459000` | Giá (VND), app tự hiện `459.000đ` |
| `oldPrice` | `559000` | Giá gốc: hiện gạch ngang + nhãn `-18%` |
| `priceLabel` | `"Từ 459k"` | Tùy chọn, ghi đè chữ giá |
| `badge` | `"Bán chạy"` | Nhãn góc ảnh (ưu tiên hơn % giảm) |
| `link`, `partner` | link affiliate, `shopee` | Mở khi bấm (qua function `go` nếu có) |
| `isSponsored` | `true` | Nhãn "Tài trợ" (bắt buộc với vị trí trả phí) |
| `categoryId`, `occasion` | `bo-me`, `tet-2027` | Nhóm lọc và dịp lễ |
| `giftStats` | do Cloud Function `go` ghi | – |

Comment đầu mỗi file model có ví dụ JSON đầy đủ.

## Storage

Đường dẫn cố định, document chỉ lưu đường dẫn: `occasions/<id>/`, `videoTemplates/<id>/`, `greetings/<id>/`, `gifts/<id>.jpg`, `fonts/`, `music/`.
Ảnh quà: vuông 600×600. Nền thiệp: 1080×1350. Ảnh nền trang chủ: 780×840.
Nhạc nền: AAC `.m4a` 160 kbps, chuẩn hoá -16 LUFS. Hai bài có sẵn (`music/xuan-sum-vay.m4a`, `music/am-ap-dau-nam.m4a`) là nhạc gốc tạo bằng `tool/music/synth_music.py` (TuKA sở hữu, không cần giấy phép). Nhạc mua/thuê ngoài: ghi số hợp đồng vào trường `license`.

## Quyền

`firebase/firestore.rules`, `firebase/storage.rules`: ai cũng **đọc** được nội dung, chỉ tài khoản có claim `admin` được **ghi**. Gán claim: `node firebase/scripts/set-admin.js <dev|prod> <email>`.

## Quy trình thêm nội dung (quà, mẫu, thiệp, banner)

1. Upload ảnh vào đúng thư mục Storage.
2. Tạo document với `enabled: true`, `audience: "testers"`.
3. Mở bản dev/thử nghiệm kiểm tra hiển thị.
4. Đổi `audience` thành `"all"`, đặt `startAt`/`endAt`.
5. Tăng `config/app.contentVersion` thêm 1.

Dữ liệu mẫu trong repo dùng link `example.com` và `audience: testers` cho quà: thay link affiliate thật trước khi mở cho mọi người.

## Bắt buộc cập nhật – quy trình an toàn

1. Đợi bản mới **đã hiện trên cả Google Play và App Store** (tìm thử trên máy thật).
2. Đặt `forceUpdate.android.minVersion` / `ios.minVersion` = phiên bản mới. Hai nền tảng có thể khác nhau.
3. Bật `forceUpdate.enabled = true`.
4. Theo dõi Analytics/Crashlytics vài giờ. Có vấn đề: tắt `enabled` là mọi máy mở lại ngay.

Thử trước không cần sửa Firestore: Debug Panel > "Giả lập bắt buộc cập nhật".

## Chi phí đọc

App chỉ nghe realtime `config/app`. Collection nội dung đọc từ cache offline khi `contentVersion` không đổi, nên mỗi người dùng chỉ tốn lượt đọc server khi bạn thực sự sửa nội dung. Đặt cảnh báo ngân sách trong Google Cloud Billing cho cả hai project.

## Cloud Function `go`

`firebase/functions/src/index.ts`. `GET /go/<giftId>` → cộng `giftStats/<giftId>.clicks` và `daily.<ngày>` → chuyển 302 sang link sàn. Xem log: `cd firebase/functions && npm run logs`.

## Việc nên làm sau MVP

- Xác thực biên lai mua trong app bằng Cloud Function (hiện app tin kết quả từ Store trên máy).
- Trang quản trị nhỏ (upload ảnh, kéo thứ tự, hẹn giờ) thay cho sửa tay trên Console.
