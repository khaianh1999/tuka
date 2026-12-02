// ============================================================================
// ContentMeta – các trường điều khiển CHUNG của mọi document nội dung
// ----------------------------------------------------------------------------
// Mỗi document trong occasions, videoTemplates, greetingTemplates, couplets,
// fonts, musicTracks, giftCategories, gifts, banners đều có:
//
//   enabled        bool      tắt là ẩn ngay
//   startAt/endAt  thời gian khung giờ hiển thị (bỏ trống = không giới hạn)
//   priority       int       số lớn hiện trước
//   platforms      [string]  ["android","ios"], bỏ trống = cả hai
//   minAppVersion  string    app thấp hơn thì không thấy (tránh crash mẫu mới)
//   audience       string    "all" | "testers" (chỉ bản thử nghiệm thấy)
//   occasion       string    dịp lễ, vd "tet-2027" (tùy collection)
// ============================================================================

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_version.dart';
import '../../../core/utils/json_read.dart';

enum Audience { all, testers }

@immutable
class ContentMeta {
  const ContentMeta({
    required this.id,
    this.enabled = true,
    this.startAt,
    this.endAt,
    this.priority = 0,
    this.platforms = const [],
    this.minAppVersion = AppVersion.zero,
    this.audience = Audience.all,
    this.occasion,
  });

  factory ContentMeta.fromMap(String id, Map<String, dynamic> m) => ContentMeta(
        id: id,
        enabled: m.boolean('enabled'),
        startAt: m.time('startAt'),
        endAt: m.time('endAt'),
        priority: m.integer('priority'),
        platforms: m.strings('platforms'),
        minAppVersion: AppVersion.parse(m.strOrNull('minAppVersion')),
        audience:
            m.str('audience', 'all') == 'testers' ? Audience.testers : Audience.all,
        occasion: m.strOrNull('occasion'),
      );

  final String id;
  final bool enabled;
  final DateTime? startAt;
  final DateTime? endAt;
  final int priority;
  final List<String> platforms;
  final AppVersion minAppVersion;
  final Audience audience;
  final String? occasion;
}

/// Mọi model nội dung implement interface này để dùng chung bộ lọc.
abstract interface class HasContentMeta {
  ContentMeta get meta;
}
