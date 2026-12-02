// ============================================================================
// Gift / GiftCategory – gian hàng quà (collections `gifts`, `giftCategories`)
// ----------------------------------------------------------------------------
// gifts/{id}:
// {
//   "enabled": true, "priority": 20, "occasion": "tet-2027",
//   "startAt": "2026-12-16", "endAt": "2027-02-10", "audience": "all",
//   "categoryId": "bo-me",
//   "name": "Hộp quà Tết đỏ", "shop": "Tên shop",
//   "price": 459000,                     // số (VND) -> app hiện "459.000đ"
//   "oldPrice": 559000,                  // tùy chọn: giá gạch ngang + "-18%"
//   "priceLabel": "Từ 459k",             // tùy chọn: ghi đè chữ hiển thị giá
//   "badge": "Bán chạy",                 // tùy chọn: nhãn góc ảnh
//   "image": "gifts/hop-qua-tet-do.webp",
//   "link": "https://s.shopee.vn/...",   // link affiliate gốc
//   "partner": "shopee",                 // shopee | tiktokshop | lazada | direct
//   "isSponsored": true                  // hiện nhãn "Tài trợ"
// }
// giftCategories/{id}: { "enabled": true, "priority": 10, "name": "Bố mẹ" }
// ============================================================================

import 'package:flutter/foundation.dart';

import '../../../core/utils/json_read.dart';
import '../../content/domain/content_meta.dart';

@immutable
class Gift implements HasContentMeta {
  const Gift({
    required this.meta,
    required this.categoryId,
    required this.name,
    required this.shop,
    required this.priceLabel,
    required this.image,
    required this.link,
    required this.partner,
    required this.isSponsored,
    this.price = 0,
    this.oldPrice = 0,
    this.badge = '',
  });

  factory Gift.fromDoc(String id, Map<String, dynamic> m) => Gift(
        meta: ContentMeta.fromMap(id, m),
        categoryId: m.str('categoryId'),
        name: m.str('name', id),
        shop: m.str('shop'),
        priceLabel: m.str('priceLabel'),
        image: m.str('image'),
        link: m.str('link'),
        partner: m.str('partner', 'direct'),
        isSponsored: m.boolean('isSponsored'),
        price: m.integer('price'),
        oldPrice: m.integer('oldPrice'),
        badge: m.str('badge'),
      );

  @override
  final ContentMeta meta;
  final String categoryId;
  final String name;
  final String shop;
  final String priceLabel;
  final String image;
  final String link;
  final String partner;
  final bool isSponsored;

  /// Giá bán (VND). 0 = không hiện số, dùng [priceLabel].
  final int price;

  /// Giá gốc (VND) để hiện gạch ngang; 0 hoặc <= price thì bỏ qua.
  final int oldPrice;

  /// Nhãn nhỏ góc ảnh, vd "Bán chạy", "Freeship". Rỗng = không hiện.
  final String badge;

  String get id => meta.id;

  /// Chữ giá hiển thị: ưu tiên [priceLabel], không có thì định dạng [price].
  String get displayPrice =>
      priceLabel.isNotEmpty ? priceLabel : (price > 0 ? formatVnd(price) : '');

  /// Giá gốc đã định dạng, null khi không có giảm giá.
  String? get displayOldPrice => (oldPrice > price && price > 0) ? formatVnd(oldPrice) : null;

  /// Phần trăm giảm (làm tròn), 0 khi không giảm.
  int get discountPercent =>
      (oldPrice > price && price > 0) ? ((oldPrice - price) * 100 / oldPrice).round() : 0;
}

/// 459000 -> "459.000đ"
String formatVnd(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${b}đ';
}

@immutable
class GiftCategory implements HasContentMeta {
  const GiftCategory({required this.meta, required this.name});

  factory GiftCategory.fromDoc(String id, Map<String, dynamic> m) =>
      GiftCategory(meta: ContentMeta.fromMap(id, m), name: m.str('name', id));

  @override
  final ContentMeta meta;
  final String name;

  String get id => meta.id;
}
