// ============================================================================
// LegalScreen – trang Chính sách quyền riêng tư & Điều khoản sử dụng (in-app)
// Phục vụ màn Gói VIP (yêu cầu của App Store / Google Play) và Cài đặt.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

enum LegalDocType { privacy, terms }

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.docType});

  final LegalDocType docType;

  @override
  Widget build(BuildContext context) {
    final isPrivacy = docType == LegalDocType.privacy;
    final title = isPrivacy ? 'Chính sách quyền riêng tư' : 'Điều khoản sử dụng';
    final sections = isPrivacy ? _privacySections : _termsSections;
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Quay lại',
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
                    color: AppColors.ivory,
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go(Routes.home),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: AppTheme.display(22)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      isPrivacy
                          ? 'Cam kết cốt lõi: Ảnh và video của bạn được xử lý hoàn toàn trên điện thoại, KHÔNG bao giờ tải lên máy chủ.'
                          : 'Áp dụng cho ứng dụng TuKA (Android & iOS) · Cập nhật lần cuối: 12/2026.',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.ivory,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (final s in sections) ...[
                    Text(
                      s.heading,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.body,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section {
  const _Section(this.heading, this.body);
  final String heading;
  final String body;
}

const _privacySections = <_Section>[
  _Section(
    '1. Dữ liệu ảnh và video cá nhân',
    'TuKA chỉ đọc thư viện ảnh trên thiết bị khi bạn chủ động cấp quyền (Toàn bộ hoặc Một số ảnh). '
        'Quá trình chọn ảnh, dựng video bằng FFmpeg và xuất ảnh thiệp diễn ra hoàn toàn ngoại tuyến ngay trên máy bạn. '
        'Ứng dụng không thu thập, không sao chép và không tải ảnh, video hay lời chúc cá nhân lên bất kỳ máy chủ nào.',
  ),
  _Section(
    '2. Không cần tài khoản',
    'Bạn không cần đăng ký hay đăng nhập tài khoản để sử dụng TuKA. Trạng thái gói VIP và lịch sử video/thiệp đã tạo được lưu cục bộ trên thiết bị.',
  ),
  _Section(
    '3. Dữ liệu chẩn đoán & đo lường ẩn danh',
    'Ứng dụng sử dụng Firebase Analytics và Crashlytics để ghi nhận các sự kiện kỹ thuật ẩn danh (như tỷ lệ dựng video thành công, mã lỗi khi app gặp sự cố) nhằm cải thiện độ ổn định. '
        'Không có thông tin định danh cá nhân, tên file ảnh, vị trí hay nội dung chữ bạn gõ được gửi đi.',
  ),
  _Section(
    '4. Quảng cáo và liên kết quà tặng',
    'Quảng cáo có thưởng do Google AdMob cung cấp chỉ xuất hiện khi bạn chủ động chọn mở khóa bản HD. '
        'Khi bạn bấm vào sản phẩm gợi ý trong Gian hàng quà, hệ thống chỉ ghi nhận lượt bấm ẩn danh theo mã sản phẩm để mở trang thương mại điện tử bên ngoài.',
  ),
  _Section(
    '5. Quyền kiểm soát của bạn',
    'Bạn có thể thu hồi hoặc thay đổi quyền truy cập ảnh bất cứ lúc nào trong phần Cài đặt > Quyền truy cập ảnh của hệ thống, '
        'cũng như xoá video/thiệp đã lưu trong mục Video của tôi.',
  ),
];

const _termsSections = <_Section>[
  _Section(
    '1. Phạm vi sử dụng',
    'TuKA cung cấp công cụ tạo video kỷ niệm và thiệp chúc mừng theo dịp lễ Việt Nam ngay trên thiết bị di động cho mục đích cá nhân và gia đình.',
  ),
  _Section(
    '2. Gói VIP & thanh toán trong ứng dụng',
    'Gói mùa Tết và Gói năm là các gói trả một lần thông qua Google Play Billing hoặc Apple App Store (không tự động gia hạn). '
        'Khi đổi thiết bị cùng tài khoản Store, bạn có thể bấm "Khôi phục giao dịch" ở màn Gói VIP hoặc Cài đặt. '
        'Việc hoàn tiền tuân theo chính sách chính thức của Google Play và Apple App Store.',
  ),
  _Section(
    '3. Bản quyền nhạc và nội dung người dùng',
    'Các mẫu, họa tiết, font chữ và nhạc nền tích hợp sẵn trong TuKA đều có giấy phép sử dụng hợp lệ. '
        'Khi bạn chọn nhạc từ bộ nhớ máy để ghép vào video và đăng lên mạng xã hội, bạn chịu trách nhiệm bảo đảm quyền sử dụng hợp pháp đối với tệp âm thanh đó.',
  ),
  _Section(
    '4. Gian hàng quà tặng (Affiliate)',
    'Một số sản phẩm trong Gian hàng quà có nhãn "Tài trợ" hoặc liên kết tiếp thị liên kết tới sàn thương mại điện tử (Shopee, TikTok Shop, Lazada). '
        'TuKA không trực tiếp bán hàng hay giao hàng; mọi giao dịch mua sắm thực hiện theo chính sách của sàn tương ứng.',
  ),
];
