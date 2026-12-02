// ============================================================================
// FirebaseBootstrap – khởi tạo Firebase đúng môi trường
// ----------------------------------------------------------------------------
// 1. Chọn FirebaseOptions theo flavor (dev -> tuka-dev, prod -> tuka-prod).
// 2. Bật cache offline của Firestore (không giới hạn dung lượng) để app
//    dùng được nội dung khi mất mạng và giảm số lượt đọc.
// 3. Gắn Crashlytics bắt mọi lỗi Flutter và lỗi bất đồng bộ.
// 4. Ở dev: tắt thu thập Crashlytics để không lẫn dữ liệu thật.
// ============================================================================

import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../logging/app_logger.dart';
import 'firebase_options_dev.dart';
import 'firebase_options_prod.dart';

abstract final class FirebaseBootstrap {
  static final _log = AppLogger.tag('Firebase');

  static Future<void> init(AppConfig config) async {
    final options = config.isProd
        ? ProdFirebaseOptions.currentPlatform
        : DevFirebaseOptions.currentPlatform;

    await Firebase.initializeApp(options: options);
    _log.i('Đã khởi tạo Firebase project=${options.projectId}');

    // Cache offline: Firestore tự trả dữ liệu cache khi không có mạng.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );

    // Crashlytics: chỉ thu thập ở prod và không phải bản debug.
    final collect = config.isProd && !kDebugMode;
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(collect);
    await FirebaseCrashlytics.instance.setCustomKey('flavor', config.flavor.name);

    FlutterError.onError = (details) {
      _log.e('FlutterError: ${details.exceptionAsString()}',
          details.exception, details.stack);
      if (collect) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      } else {
        FlutterError.presentError(details);
      }
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      _log.e('Lỗi bất đồng bộ chưa bắt', error, stack);
      if (collect) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      }
      return true;
    };
  }
}
