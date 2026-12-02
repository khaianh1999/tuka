// ============================================================================
// Occasion – dịp lễ & theme (collection `occasions`)
// ----------------------------------------------------------------------------
// {
//   "enabled": true, "priority": 10,
//   "startAt": "2027-01-08", "endAt": "2027-02-16",
//   "name": "Tết Đinh Mùi 2027",
//   "eyebrow": "TẾT ĐINH MÙI · 2027",
//   "shortName": "Tết",                 // ghép vào nút/tiêu đề: "Tạo video Tết"
//   "headline": "Một năm của nhà mình, kể lại trong một phút.",
//   "headlineAccent": "kể lại",         // phần in nghiêng màu nhấn (tùy chọn)
//   "giftTitle": "Quà Tết gửi người thương",   // tiêu đề tab Quà (tùy chọn)
//   "countdownTo": "2027-02-06",
//   "countdownLabel": "nữa là mùng 1 Tết",
//   "heroImage": "occasions/tet-2027/hero.webp",
//   "colors": { "accent": "#F2C45A", "background": "#120807" }
// }
// Theme đang chạy = `config/app.activeOccasion`; không có thì lấy dịp hiển
// thị có priority cao nhất.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/utils/json_read.dart';
import '../content/data/content_repository.dart';
import '../content/domain/content_meta.dart';
import '../remote_config/data/remote_config_repository.dart';

@immutable
class Occasion implements HasContentMeta {
  const Occasion({
    required this.meta,
    required this.name,
    required this.eyebrow,
    required this.headline,
    this.shortName = '',
    this.headlineAccent,
    this.giftTitle,
    required this.accent,
    required this.background,
    this.heroImage,
    this.countdownTo,
    this.countdownLabel,
  });

  factory Occasion.fromDoc(String id, Map<String, dynamic> m) {
    final colors = m.obj('colors');
    return Occasion(
      meta: ContentMeta.fromMap(id, m),
      name: m.str('name', id),
      eyebrow: m.str('eyebrow'),
      headline: m.str('headline'),
      shortName: m.str('shortName'),
      headlineAccent: m.strOrNull('headlineAccent'),
      giftTitle: m.strOrNull('giftTitle'),
      accent: parseHexColor(colors.strOrNull('accent')) ?? AppColors.gold,
      background:
          parseHexColor(colors.strOrNull('background')) ?? AppColors.lacquer,
      heroImage: m.strOrNull('heroImage'),
      countdownTo: m.time('countdownTo'),
      countdownLabel: m.strOrNull('countdownLabel'),
    );
  }

  @override
  final ContentMeta meta;
  final String name;
  final String eyebrow;
  final String headline;

  /// Tên ngắn của dịp, vd "Tết", "Trung thu". Rỗng = không ghép.
  final String shortName;

  /// Đoạn trong [headline] được in nghiêng màu nhấn.
  final String? headlineAccent;

  /// Tiêu đề tab Quà trong dịp này.
  final String? giftTitle;
  final Color accent;
  final Color background;
  final String? heroImage;
  final DateTime? countdownTo;
  final String? countdownLabel;

  /// Số ngày còn lại tới [countdownTo], null nếu không đếm ngược hoặc đã qua.
  int? daysLeft(DateTime now) {
    if (countdownTo == null) return null;
    final d = DateTime(countdownTo!.year, countdownTo!.month, countdownTo!.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return d >= 0 ? d : null;
  }
}

/// Mục nội dung có thuộc dịp [active] không. Mục không gắn `occasion`
/// (quanh năm) luôn thuộc; chưa có dịp nào đang chạy thì nhận hết.
bool forOccasion(String? item, String? active) =>
    item == null || item.isEmpty || active == null || item == active;

/// "#F2C45A" | "F2C45A" | "#FFF2C45A" -> Color. Sai định dạng trả null.
Color? parseHexColor(String? hex) {
  if (hex == null) return null;
  var h = hex.replaceAll('#', '').trim();
  if (h.length == 6) h = 'FF$h';
  final v = int.tryParse(h, radix: 16);
  return v == null || h.length != 8 ? null : Color(v);
}

/// Danh sách dịp lễ đang hiển thị (đã lọc, đã sắp xếp).
final occasionsProvider = FutureProvider<List<Occasion>>(
  (ref) async {
    final version = ref.watch(contentVersionProvider);
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.occasions,
          Occasion.fromDoc,
          contentVersion: version,
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'occasionsProvider',
);

/// Dịp lễ đang chạy (null khi chưa tải xong hoặc không có dịp nào).
final activeOccasionProvider = Provider<Occasion?>(
  (ref) {
    final list = ref.watch(occasionsProvider).valueOrNull ?? const [];
    if (list.isEmpty) return null;
    final activeId = ref.watch(remoteConfigProvider).activeOccasion;
    return list.firstWhere(
      (o) => o.meta.id == activeId,
      orElse: () => list.first,
    );
  },
  name: 'activeOccasionProvider',
);

/// Màu nhấn cho ThemeData. Đổi dịp lễ trên Firestore -> app đổi màu ngay.
final accentColorProvider = Provider<Color>(
  (ref) => ref.watch(activeOccasionProvider)?.accent ?? AppColors.gold,
  name: 'accentColorProvider',
);

/// Màu nền chính cho ThemeData theo dịp lễ (vd Trung thu đêm xanh, Giáng sinh xanh thông).
final backgroundColorProvider = Provider<Color>(
  (ref) => ref.watch(activeOccasionProvider)?.background ?? AppColors.lacquer,
  name: 'backgroundColorProvider',
);
