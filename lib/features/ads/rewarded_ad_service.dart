// ============================================================================
// RewardedAdService – quảng cáo có thưởng "Xem 1 quảng cáo để mở bản HD"
// ----------------------------------------------------------------------------
// Nguyên tắc (tài liệu mục 2, 9):
//   - Chỉ hiện khi NGƯỜI DÙNG chủ động bấm, không bao giờ tự bật.
//   - Không hiện trong lúc đang dựng video hoặc lúc vừa mở app.
//   - Có công tắc từ xa: config/app.features.rewardedAd.
// Bản dev dùng ID quảng cáo thử nghiệm của Google (trong config/*.dev.json).
// ============================================================================

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/analytics/app_analytics.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../../core/platform/app_info.dart';

class RewardedAdService {
  RewardedAdService(this._info);

  final AppInfo _info;
  static final _log = AppLogger.tag('RewardedAd');
  RewardedAd? _ad;
  bool _loading = false;

  /// Gọi một lần lúc khởi động (bootstrap), chạy nền.
  static Future<void> initializeSdk() async {
    try {
      final status = await MobileAds.instance.initialize();
      _log.i('AdMob sẵn sàng: ${status.adapterStatuses.length} adapter');
    } catch (e, s) {
      _log.e('Khởi tạo AdMob lỗi', e, s);
    }
  }

  String get _unitId => _info.isIOS
      ? AppConfig.instance.admobRewardedIos
      : AppConfig.instance.admobRewardedAndroid;

  /// Tải trước quảng cáo (gọi khi vào màn Xem trước).
  Future<void> preload() async {
    if (_ad != null || _loading) return;
    _loading = true;
    final done = Completer<void>();
    await RewardedAd.load(
      adUnitId: _unitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _log.d('Đã tải quảng cáo có thưởng');
          _ad = ad;
          _loading = false;
          done.complete();
        },
        onAdFailedToLoad: (err) {
          _log.w('Tải quảng cáo lỗi: ${err.code} ${err.message}');
          _loading = false;
          done.complete();
        },
      ),
    );
    return done.future;
  }

  /// Hiện quảng cáo. Trả về true nếu người dùng xem đủ để nhận thưởng.
  Future<bool> showForReward() async {
    if (_ad == null) await preload();
    final ad = _ad;
    if (ad == null) {
      throw const AppException(
        ErrorCodes.adNotReady,
        'Chưa có quảng cáo lúc này, bạn thử lại sau ít phút nhé.',
      );
    }
    _ad = null;
    final result = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _log.i('Đóng quảng cáo, nhận thưởng=$earned');
        if (!result.isCompleted) result.complete(earned);
        unawaited(preload());
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        a.dispose();
        _log.w('Không hiện được quảng cáo: ${err.message}');
        if (!result.isCompleted) result.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, reward) {
      earned = true;
      _log.d('Nhận thưởng ${reward.amount} ${reward.type}');
      unawaited(AppAnalytics.rewardedAdCompleted());
    });
    return result.future;
  }
}

final rewardedAdServiceProvider = Provider<RewardedAdService>(
  (ref) => RewardedAdService(ref.watch(appInfoProvider)),
  name: 'rewardedAdServiceProvider',
);
