// ============================================================================
// AppConfig – cấu hình TĨNH theo môi trường (dev/prod)
// ----------------------------------------------------------------------------
// Nguồn: file JSON trong thư mục /config, truyền vào lúc build/run:
//
//   flutter run   --dart-define-from-file=config/app_config.dev.json
//   flutter build appbundle --dart-define-from-file=config/app_config.prod.json
//
// Phân biệt 2 loại cấu hình trong TuKA:
//   1. AppConfig (file này): cố định theo bản build, KHÔNG đổi được sau khi
//      phát hành (id quảng cáo, id gói mua, flavor, mức log...).
//   2. RemoteAppConfig (features/remote_config): đọc realtime từ Firestore
//      `config/app`, đổi được bất cứ lúc nào (bắt buộc cập nhật, bật/tắt
//      tính năng, contentVersion...).
//
// Mọi giá trị đọc bằng String.fromEnvironment nên là hằng số lúc biên dịch.
// Thiếu khóa nào thì dùng giá trị mặc định an toàn bên dưới.
// ============================================================================

import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';

/// Môi trường build.
enum Flavor { dev, prod }

/// Cấu hình tĩnh của bản build hiện tại. Truy cập qua [AppConfig.instance].
@immutable
class AppConfig {
  const AppConfig._({
    required this.flavor,
    required this.appName,
    required this.logLevel,
    required this.enableDebugPanel,
    required this.isTesterBuild,
    required this.firebaseRegion,
    required this.giftRedirectBaseUrl,
    required this.androidStoreUrl,
    required this.iosStoreUrl,
    required this.admobRewardedAndroid,
    required this.admobRewardedIos,
    required this.admobInterstitialAndroid,
    required this.admobInterstitialIos,
    required this.iapTetSeasonId,
    required this.iapYearlyId,
    required this.videoMaxSeconds,
    required this.videoWidth,
    required this.videoHeight,
    required this.cardExportWidth,
    required this.cardExportHeight,
  });

  /// Đọc toàn bộ khóa từ --dart-define-from-file.
  factory AppConfig._fromEnvironment() {
    const flavorRaw = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    return AppConfig._(
      flavor: flavorRaw == 'prod' ? Flavor.prod : Flavor.dev,
      appName: const String.fromEnvironment('APP_NAME', defaultValue: 'TuKA'),
      logLevel: LogLevel.parse(
        const String.fromEnvironment('LOG_LEVEL', defaultValue: 'debug'),
      ),
      enableDebugPanel: const bool.fromEnvironment('ENABLE_DEBUG_PANEL'),
      isTesterBuild: const bool.fromEnvironment('IS_TESTER_BUILD'),
      firebaseRegion: const String.fromEnvironment(
        'FIREBASE_REGION',
        defaultValue: 'asia-southeast1',
      ),
      giftRedirectBaseUrl:
          const String.fromEnvironment('GIFT_REDIRECT_BASE_URL'),
      androidStoreUrl: const String.fromEnvironment('ANDROID_STORE_URL'),
      iosStoreUrl: const String.fromEnvironment('IOS_STORE_URL'),
      admobRewardedAndroid:
          const String.fromEnvironment('ADMOB_REWARDED_ANDROID'),
      admobRewardedIos: const String.fromEnvironment('ADMOB_REWARDED_IOS'),
      admobInterstitialAndroid:
          const String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID'),
      admobInterstitialIos:
          const String.fromEnvironment('ADMOB_INTERSTITIAL_IOS'),
      iapTetSeasonId: const String.fromEnvironment(
        'IAP_TET_SEASON_ID',
        defaultValue: 'tuka_tet_2027',
      ),
      iapYearlyId:
          const String.fromEnvironment('IAP_YEARLY_ID', defaultValue: 'tuka_yearly'),
      videoMaxSeconds:
          const int.fromEnvironment('VIDEO_MAX_SECONDS', defaultValue: 45),
      videoWidth: const int.fromEnvironment('VIDEO_WIDTH', defaultValue: 720),
      videoHeight: const int.fromEnvironment('VIDEO_HEIGHT', defaultValue: 1280),
      cardExportWidth:
          const int.fromEnvironment('CARD_EXPORT_WIDTH', defaultValue: 1080),
      cardExportHeight:
          const int.fromEnvironment('CARD_EXPORT_HEIGHT', defaultValue: 1350),
    );
  }

  /// Instance dùng chung, khởi tạo một lần khi app chạy.
  static final AppConfig instance = AppConfig._fromEnvironment();

  final Flavor flavor;
  final String appName;
  final LogLevel logLevel;

  /// Bật màn Debug Panel (chỉ nên bật ở dev).
  final bool enableDebugPanel;

  /// Bản dành cho người thử nghiệm: thấy được nội dung `audience: testers`.
  final bool isTesterBuild;

  final String firebaseRegion;

  /// URL Cloud Function đếm lượt bấm quà rồi chuyển hướng: `<base>/<giftId>`.
  final String giftRedirectBaseUrl;

  /// Link Store dự phòng khi Firestore chưa có storeUrl.
  final String androidStoreUrl;
  final String iosStoreUrl;

  final String admobRewardedAndroid;
  final String admobRewardedIos;
  final String admobInterstitialAndroid;
  final String admobInterstitialIos;
  final String iapTetSeasonId;
  final String iapYearlyId;

  final int videoMaxSeconds;
  final int videoWidth;
  final int videoHeight;
  final int cardExportWidth;
  final int cardExportHeight;

  bool get isDev => flavor == Flavor.dev;
  bool get isProd => flavor == Flavor.prod;

  /// Danh sách id gói mua trong app (dùng khi query Store).
  Set<String> get iapProductIds => {iapTetSeasonId, iapYearlyId};

  /// Bản đồ để in ra Debug Panel / log lúc khởi động. Không chứa bí mật.
  Map<String, Object> toDebugMap() => {
        'flavor': flavor.name,
        'appName': appName,
        'logLevel': logLevel.name,
        'enableDebugPanel': enableDebugPanel,
        'isTesterBuild': isTesterBuild,
        'firebaseRegion': firebaseRegion,
        'giftRedirectBaseUrl': giftRedirectBaseUrl,
        'video': '${videoWidth}x$videoHeight, max ${videoMaxSeconds}s',
        'cardExport': '${cardExportWidth}x$cardExportHeight',
      };
}
