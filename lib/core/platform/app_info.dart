// ============================================================================
// AppInfo – thông tin bản cài đặt hiện tại (phiên bản, nền tảng)
// ----------------------------------------------------------------------------
// Đọc một lần lúc khởi động (bootstrap) rồi cung cấp qua [appInfoProvider].
// `platformKey` khớp với khóa trong Firestore: "android" | "ios".
// ============================================================================

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../utils/app_version.dart';

@immutable
class AppInfo {
  const AppInfo({
    required this.version,
    required this.buildNumber,
    required this.packageName,
    required this.platformKey,
  });

  static Future<AppInfo> load() async {
    final p = await PackageInfo.fromPlatform();
    return AppInfo(
      version: AppVersion.parse(p.version),
      buildNumber: p.buildNumber,
      packageName: p.packageName,
      platformKey: Platform.isIOS ? 'ios' : 'android',
    );
  }

  final AppVersion version;
  final String buildNumber;
  final String packageName;

  /// "android" hoặc "ios".
  final String platformKey;

  bool get isIOS => platformKey == 'ios';

  @override
  String toString() => '$packageName $version+$buildNumber ($platformKey)';
}

/// Được override trong bootstrap bằng giá trị thật.
final appInfoProvider = Provider<AppInfo>(
  (ref) => throw UnimplementedError('appInfoProvider chưa được override'),
  name: 'appInfoProvider',
);
