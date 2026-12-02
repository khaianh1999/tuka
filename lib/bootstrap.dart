// ============================================================================
// bootstrap – mọi việc phải xong TRƯỚC khi vẽ khung hình đầu tiên
// ----------------------------------------------------------------------------
//   1. Cấu hình logger theo AppConfig (mức log, có gửi Crashlytics không).
//   2. Khởi tạo Firebase đúng môi trường + Crashlytics.
//   3. Đọc AppInfo (phiên bản) và SharedPreferences.
//   4. Khởi tạo quảng cáo (không chờ, chạy nền).
//   5. Chạy app trong ProviderScope, override các provider cần giá trị thật.
// Lỗi ở bước 2 (thường do chưa chạy flutterfire configure) hiện màn lỗi rõ
// ràng thay vì màn trắng.
// ============================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/analytics/app_analytics.dart';
import 'core/config/app_config.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/provider_logger.dart';
import 'core/platform/app_info.dart';
import 'features/ads/rewarded_ad_service.dart';
import 'features/content/data/content_repository.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.instance;
  final log = AppLogger.tag('Bootstrap');

  AppLogger.configure(
    minLevel: config.logLevel,
    sendToCrashlytics: config.isProd,
  );
  log.i('Khởi động ${config.appName} | ${config.toDebugMap()}');

  try {
    await FirebaseBootstrap.init(config);
  } catch (e, s) {
    log.e('Khởi tạo Firebase thất bại', e, s);
    runApp(_StartupErrorApp(error: e));
    return;
  }

  unawaited(AppAnalytics.markAppOpen());

  final info = await AppInfo.load();
  final prefs = await SharedPreferences.getInstance();
  log.i('AppInfo: $info');

  unawaited(RewardedAdService.initializeSdk());

  runApp(
    ProviderScope(
      observers: [if (config.isDev) ProviderLogger()],
      overrides: [
        appInfoProvider.overrideWithValue(info),
        sharedPrefsProvider.overrideWithValue(prefs),
      ],
      child: const TukaApp(),
    ),
  );
}

/// Màn hiện khi không khởi động được (thường gặp lúc mới cài đặt dự án).
class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Text(
                'Không khởi động được TuKA.\n\n$error\n\n'
                'Nếu đang cài dự án: chạy flutterfire configure (docs/SETUP.md).',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
