// Kiểm tra: lọc nội dung theo dịp lễ và hiển thị giá quà.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/gifts/domain/gift.dart';
import 'package:tuka/features/occasions/occasion.dart';

Gift _gift({int price = 0, int oldPrice = 0, String label = ''}) => Gift.fromDoc('g', {
      'enabled': true,
      'name': 'Hộp quà',
      'price': price,
      'oldPrice': oldPrice,
      'priceLabel': label,
    });

void main() {
  group('forOccasion', () {
    test('mục quanh năm (không gắn dịp) luôn hiện', () {
      expect(forOccasion(null, 'tet-2027'), isTrue);
      expect(forOccasion('', 'tet-2027'), isTrue);
    });
    test('chỉ hiện mục của dịp đang chạy', () {
      expect(forOccasion('tet-2027', 'tet-2027'), isTrue);
      expect(forOccasion('trung-thu-2027', 'tet-2027'), isFalse);
    });
    test('chưa có dịp nào chạy thì nhận hết', () {
      expect(forOccasion('trung-thu-2027', null), isTrue);
    });
  });

  group('Giá quà', () {
    test('định dạng VND có dấu chấm', () {
      expect(formatVnd(459000), '459.000đ');
      expect(formatVnd(1250000), '1.250.000đ');
      expect(formatVnd(99000), '99.000đ');
    });
    test('priceLabel ghi đè giá số', () {
      expect(_gift(price: 459000, label: 'Từ 459k').displayPrice, 'Từ 459k');
      expect(_gift(price: 459000).displayPrice, '459.000đ');
    });
    test('giảm giá: giá gốc + phần trăm làm tròn', () {
      final g = _gift(price: 459000, oldPrice: 559000);
      expect(g.displayOldPrice, '559.000đ');
      expect(g.discountPercent, 18);
    });
    test('giá gốc không lớn hơn giá bán thì không coi là giảm', () {
      final g = _gift(price: 459000, oldPrice: 400000);
      expect(g.displayOldPrice, isNull);
      expect(g.discountPercent, 0);
    });
  });
}
