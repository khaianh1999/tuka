// ============================================================================
// StoreUpdater – mở luồng cập nhật app
// ----------------------------------------------------------------------------
// Android: thử In-App Update kiểu IMMEDIATE của Google Play (toàn màn hình,
//          tải và cài ngay). Không khả dụng (cài ngoài Play, máy giả lập, Play
//          chưa thấy bản mới) -> mở link Store.
// iOS:     không có API tương đương -> mở link App Store.
//
// Link Store ưu tiên lấy từ Firestore (forceUpdate.<platform>.storeUrl),
// thiếu thì dùng link trong AppConfig.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/platform/app_info.dart';

class StoreUpdater {
  StoreUpdater(this._info);

  final AppInfo _info;
  final _log = AppLogger.tag('StoreUpdater');

  /// Trả về true nếu đã mở được một luồng cập nhật.
  Future<bool> startUpdate({String? storeUrl}) async {
    if (!_info.isIOS && await _tryAndroidImmediateUpdate()) return true;
    return _openStore(storeUrl);
  }

  Future<bool> _tryAndroidImmediateUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      _log.d('Play update: availability=${info.updateAvailability}, '
          'immediateAllowed=${info.immediateUpdateAllowed}');
      if (info.updateAvailability == UpdateAvailability.updateAvailable &&
          info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
        return true;
      }
    } catch (e, s) {
      // Thường gặp khi chạy bản debug/cài từ APK: Play không quản lý app.
      _log.w('In-App Update không khả dụng, chuyển sang mở Store', e, s);
    }
    return false;
  }

  Future<bool> _openStore(String? storeUrl) async {
    final cfg = AppConfig.instance;
    final url = (storeUrl?.isNotEmpty ?? false)
        ? storeUrl!
        : (_info.isIOS ? cfg.iosStoreUrl : cfg.androidStoreUrl);
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (ok) {
      _log.i('Đã mở Store: $url');
    } else {
      _log.e('Không mở được Store: $url');
    }
    return ok;
  }
}

final storeUpdaterProvider = Provider<StoreUpdater>(
  (ref) => StoreUpdater(ref.watch(appInfoProvider)),
  name: 'storeUpdaterProvider',
);
