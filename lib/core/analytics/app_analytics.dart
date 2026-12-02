// ============================================================================
// AppAnalytics – sự kiện đo lường ẩn danh (tài liệu mục 10)
// ----------------------------------------------------------------------------
// Chỉ gửi sự kiện ẩn danh (id mẫu, thời lượng, encoder, số giây từ lúc mở app).
// KHÔNG gửi ảnh, tên file, vị trí hay nội dung chữ người dùng gõ.
// Mọi lời gọi bọc try/catch để không bao giờ làm crash luồng chính hay unit test.
// ============================================================================

import 'package:firebase_analytics/firebase_analytics.dart';

import '../logging/app_logger.dart';

abstract final class AppAnalytics {
  static final _log = AppLogger.tag('Analytics');
  static DateTime _openedAt = DateTime.now();

  /// Số giây kể từ lúc người dùng mở app (đo KPI "< 2 phút từ mở app đến xuất").
  static int get secondsSinceOpen =>
      DateTime.now().difference(_openedAt).inSeconds.clamp(0, 86400);

  static Future<void> markAppOpen() async {
    _openedAt = DateTime.now();
    await _send('app_open');
  }

  static Future<void> renderStart({
    required String templateId,
    required int photoCount,
    required bool hasMusic,
    required bool isHd,
  }) =>
      _send('render_start', {
        'template_id': templateId,
        'photo_count': photoCount,
        'has_music': hasMusic ? 1 : 0,
        'is_hd': isHd ? 1 : 0,
      });

  static Future<void> renderSuccess({
    required String templateId,
    required int durationMs,
    required String encoder,
    required int sizeKb,
    required bool isHd,
  }) =>
      _send('render_success', {
        'template_id': templateId,
        'duration_ms': durationMs,
        'encoder': encoder,
        'size_kb': sizeKb,
        'is_hd': isHd ? 1 : 0,
      });

  static Future<void> renderFailed({
    required String templateId,
    required String errorCode,
  }) =>
      _send('render_failed', {
        'template_id': templateId,
        'error_code': errorCode,
      });

  static Future<void> videoExported({
    required String templateId,
    required bool isHd,
  }) =>
      _send('video_exported', {
        'template_id': templateId,
        'is_hd': isHd ? 1 : 0,
        'seconds_since_open': secondsSinceOpen,
      });

  static Future<void> cardExported({
    required String templateId,
    required bool isVip,
  }) =>
      _send('card_exported', {
        'template_id': templateId,
        'is_vip': isVip ? 1 : 0,
        'seconds_since_open': secondsSinceOpen,
      });

  static Future<void> paywallView() => _send('paywall_view');

  static Future<void> purchaseSuccess({required String productId}) =>
      _send('purchase_success', {'product_id': productId});

  static Future<void> rewardedAdCompleted() => _send('rewarded_ad_completed');

  static Future<void> _send(String name, [Map<String, Object>? params]) async {
    try {
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
      _log.v('Event $name ${params ?? ''}');
    } catch (e) {
      _log.v('Bỏ qua Analytics ($name): $e');
    }
  }
}
