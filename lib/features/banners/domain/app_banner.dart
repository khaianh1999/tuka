// ============================================================================
// AppBanner – banner quảng bá/thông báo động (collection `banners`)
// ----------------------------------------------------------------------------
// {
//   "enabled": true, "priority": 10, "occasion": "tet-2027",
//   "placement": "home",              // "home" | "after_export"
//   "title": "Ưu đãi Tết Đinh Mùi",
//   "subtitle": "Giảm 30% gói VIP mùa Tết",
//   "badge": "MỚI",
//   "image": "occasions/tet-2027/hero.jpg",
//   "actionRoute": "/vip",            // mở màn trong app (ưu tiên)
//   "actionUrl": "https://..."        // hoặc mở link ngoài
// }
// ============================================================================

import 'package:flutter/foundation.dart';

import '../../../core/utils/json_read.dart';
import '../../content/domain/content_meta.dart';

@immutable
class AppBanner implements HasContentMeta {
  const AppBanner({
    required this.meta,
    required this.title,
    this.subtitle = '',
    this.image = '',
    this.placement = 'home',
    this.actionUrl,
    this.actionRoute,
    this.badge = '',
  });

  factory AppBanner.fromDoc(String id, Map<String, dynamic> m) => AppBanner(
        meta: ContentMeta.fromMap(id, m),
        title: m.str('title', id),
        subtitle: m.str('subtitle'),
        image: m.str('image'),
        placement: m.str('placement', 'home'),
        actionUrl: m.strOrNull('actionUrl'),
        actionRoute: m.strOrNull('actionRoute'),
        badge: m.str('badge'),
      );

  @override
  final ContentMeta meta;
  final String title;
  final String subtitle;
  final String image;

  /// Vị trí hiển thị: "home" | "after_export".
  final String placement;
  final String? actionUrl;
  final String? actionRoute;
  final String badge;

  String get id => meta.id;
}
