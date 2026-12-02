// ============================================================================
// InterstitialAdService – quảng cáo toàn màn hình sau khi lưu bản miễn phí
// ----------------------------------------------------------------------------
// Nguyên tắc:
//   - Chỉ hiện SAU khi video đã lưu xong (không chặn việc người dùng cần làm).
//   - Không hiện cho VIP, cho bản đã mở HD bằng quảng cáo có thưởng, và tối đa
//     1 lần mỗi [minGap] (mặc định 3 phút) trong một phiên.
//   - Công tắc từ xa: config/app.features.interstitialAd.
//   - Tải trước khi vào màn Xem trước; chưa tải xong thì bỏ qua, không chờ.
// Bản dev dùng ID thử nghiệm của Google (config/app_config.dev.json).
// ============================================================================

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/config/app_config.dart';
import '../../core/logging/app_logger.dart';
import '../../core/platform/app_info.dart';

class InterstitialAdService {
  InterstitialAdService(this._info, {this.minGap = const Duration(minutes: 3)});

  final AppInfo _info;
  final Duration minGap;
  static final _log = AppLogger.tag('InterstitialAd');
  InterstitialAd? _ad;
  bool _loading = false;
  DateTime? _lastShown;

  String get _unitId => _info.isIOS
      ? AppConfig.instance.admobInterstitialIos
      : AppConfig.instance.admobInterstitialAndroid;

  Future<void> preload() async {
    if (_ad != null || _loading || _unitId.isEmpty) return;
    _loading = true;
    await InterstitialAd.load(
      adUnitId: _unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _log.d('Đã tải quảng cáo xen kẽ');
          _ad = ad;
          _loading = false;
        },
        onAdFailedToLoad: (err) {
          _log.w('Tải quảng cáo xen kẽ lỗi: ${err.code} ${err.message}');
          _loading = false;
        },
      ),
    );
  }

  /// Hiện nếu đã tải và đủ giãn cách. Trả về khi quảng cáo đóng (hoặc ngay nếu bỏ qua).
  Future<void> showIfReady() async {
    final ad = _ad;
    final last = _lastShown;
    if (ad == null) return;
    if (last != null && DateTime.now().difference(last) < minGap) {
      _log.d('Bỏ qua quảng cáo xen kẽ: vừa hiện lúc $last');
      return;
    }
    _ad = null;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        a.dispose();
        _log.w('Không hiện được quảng cáo xen kẽ: ${err.message}');
        if (!closed.isCompleted) closed.complete();
      },
    );
    _lastShown = DateTime.now();
    await ad.show();
    await closed.future;
    unawaited(preload());
  }
}

final interstitialAdServiceProvider = Provider<InterstitialAdService>(
  (ref) => InterstitialAdService(ref.watch(appInfoProvider)),
  name: 'interstitialAdServiceProvider',
);
