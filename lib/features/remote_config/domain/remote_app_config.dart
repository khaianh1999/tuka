// ============================================================================
// RemoteAppConfig – nội dung document Firestore `config/app`
// ----------------------------------------------------------------------------
// Đây là "bảng điều khiển" của TuKA. Sửa trên Firebase Console là mọi máy
// đang mở app nhận trong vài giây (app nghe realtime).
//
// {
//   "contentVersion": 12,                 // tăng khi sửa nội dung -> app tải lại
//   "activeOccasion": "tet-2027",          // theme + banner đang chạy
//   "forceUpdate": {
//     "enabled": true,
//     "android": { "minVersion": "1.2.0", "storeUrl": "..." },
//     "ios":     { "minVersion": "1.2.0", "storeUrl": "..." },
//     "title": "Cần cập nhật TuKA",
//     "message": "..."
//   },
//   "softUpdate": { "latestVersion": "1.2.1" },
//   "features": { "giftShop": true, "rewardedAd": true,
//                 "greetingCards": true, "videoExport": true }
// }
//
// Thiếu trường nào cũng không lỗi: dùng giá trị mặc định an toàn
// (không chặn cập nhật, mọi tính năng bật).
// ============================================================================

import 'package:flutter/foundation.dart';

import '../../../core/platform/app_info.dart';
import '../../../core/utils/app_version.dart';
import '../../../core/utils/json_read.dart';

/// Khóa công tắc tính năng trong `features`.
abstract final class FeatureKeys {
  static const giftShop = 'giftShop';
  static const rewardedAd = 'rewardedAd';
  static const interstitialAd = 'interstitialAd';
  static const greetingCards = 'greetingCards';
  static const videoExport = 'videoExport';
}

@immutable
class PlatformUpdateRule {
  const PlatformUpdateRule({required this.minVersion, this.storeUrl});

  factory PlatformUpdateRule.fromMap(Map<String, dynamic> m) =>
      PlatformUpdateRule(
        minVersion: AppVersion.parse(m.strOrNull('minVersion')),
        storeUrl: m.strOrNull('storeUrl'),
      );

  final AppVersion minVersion;
  final String? storeUrl;
}

@immutable
class ForceUpdateConfig {
  const ForceUpdateConfig({
    required this.enabled,
    required this.rules,
    required this.title,
    required this.message,
  });

  factory ForceUpdateConfig.fromMap(Map<String, dynamic> m) =>
      ForceUpdateConfig(
        enabled: m.boolean('enabled'),
        rules: {
          for (final key in const ['android', 'ios'])
            if (m.obj(key).isNotEmpty)
              key: PlatformUpdateRule.fromMap(m.obj(key)),
        },
        title: m.str('title', 'Cần cập nhật TuKA'),
        message: m.str(
          'message',
          'Bản mới đã sẵn sàng. Vui lòng cập nhật để tiếp tục sử dụng.',
        ),
      );

  static const disabled = ForceUpdateConfig(
    enabled: false,
    rules: {},
    title: '',
    message: '',
  );

  final bool enabled;

  /// Quy tắc theo nền tảng, khóa "android" | "ios".
  final Map<String, PlatformUpdateRule> rules;
  final String title;
  final String message;

  PlatformUpdateRule? ruleFor(AppInfo info) => rules[info.platformKey];

  /// TRUE khi phải chặn toàn màn hình:
  /// bật + có minVersion cho nền tảng này + phiên bản app NHỎ HƠN minVersion.
  /// Người đã cập nhật bằng hoặc cao hơn minVersion không bao giờ bị chặn.
  bool isBlocking(AppInfo info) {
    if (!enabled) return false;
    final rule = ruleFor(info);
    if (rule == null) return false;
    return info.version < rule.minVersion;
  }
}

@immutable
class RemoteAppConfig {
  const RemoteAppConfig({
    required this.contentVersion,
    required this.activeOccasion,
    required this.forceUpdate,
    required this.latestVersion,
    required this.features,
    this.fromCache = false,
  });

  factory RemoteAppConfig.fromMap(
    Map<String, dynamic> m, {
    bool fromCache = false,
  }) =>
      RemoteAppConfig(
        contentVersion: m.integer('contentVersion'),
        activeOccasion: m.strOrNull('activeOccasion'),
        forceUpdate: ForceUpdateConfig.fromMap(m.obj('forceUpdate')),
        latestVersion:
            AppVersion.parse(m.obj('softUpdate').strOrNull('latestVersion')),
        features: m.obj('features').map(
              (k, v) => MapEntry(k, v is bool ? v : v.toString() == 'true'),
            ),
        fromCache: fromCache,
      );

  /// Cấu hình mặc định khi chưa đọc được Firestore lần nào.
  static const fallback = RemoteAppConfig(
    contentVersion: 0,
    activeOccasion: null,
    forceUpdate: ForceUpdateConfig.disabled,
    latestVersion: AppVersion.zero,
    features: {},
  );

  /// Tăng số này trên Console => app tải lại toàn bộ collection nội dung.
  final int contentVersion;
  final String? activeOccasion;
  final ForceUpdateConfig forceUpdate;

  /// Phiên bản mới nhất (cập nhật KHÔNG bắt buộc, hiện gợi ý ở Cài đặt).
  final AppVersion latestVersion;
  final Map<String, bool> features;

  /// Dữ liệu lấy từ cache offline (mất mạng).
  final bool fromCache;

  /// Tính năng chưa khai báo coi như BẬT.
  bool isFeatureOn(String key) => features[key] ?? true;

  bool hasSoftUpdate(AppInfo info) => info.version < latestVersion;

  RemoteAppConfig copyWith({ForceUpdateConfig? forceUpdate}) => RemoteAppConfig(
        contentVersion: contentVersion,
        activeOccasion: activeOccasion,
        forceUpdate: forceUpdate ?? this.forceUpdate,
        latestVersion: latestVersion,
        features: features,
        fromCache: fromCache,
      );

  @override
  String toString() => 'RemoteAppConfig(v$contentVersion, '
      'occasion=$activeOccasion, force=${forceUpdate.enabled}, '
      'latest=$latestVersion, features=$features, cache=$fromCache)';
}
