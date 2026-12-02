// ============================================================================
// PurchaseService – gói VIP (Gói Tết, Gói năm) qua Google Play / App Store
// ----------------------------------------------------------------------------
// Luồng:
//   1. loadProducts(): hỏi Store giá thật của 2 gói (id trong AppConfig).
//   2. buy(product): mở hộp thoại mua của Store.
//   3. purchaseStream: Store báo kết quả -> _handle() -> lưu quyền VIP
//      (SharedPreferences) -> completePurchase() để Store không hoàn tiền.
//   4. restore(): khôi phục giao dịch (Apple bắt buộc có nút này).
//
// LƯU Ý BẢO MẬT: bản MVP tin kết quả từ Store trên máy. Trước khi doanh thu
// lớn, chuyển sang xác thực biên lai bằng Cloud Function (docs/FIREBASE.md).
// Cả hai gói là non-consumable trả một lần; hạn dùng tính bằng `expiresAt`.
// ============================================================================

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../content/data/content_repository.dart';

/// Trạng thái VIP lưu trên máy.
class Entitlement {
  const Entitlement({required this.productId, required this.expiresAt});

  static const none = Entitlement(productId: null, expiresAt: null);

  final String? productId;
  final DateTime? expiresAt;

  bool get isActive =>
      productId != null && (expiresAt == null || DateTime.now().isBefore(expiresAt!));

  @override
  String toString() => 'Entitlement($productId, hết hạn $expiresAt)';
}

class PurchaseService extends Notifier<Entitlement> {
  static const _kProduct = 'vip_product';
  static const _kExpires = 'vip_expires';
  final _log = AppLogger.tag('Purchase');
  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  Entitlement build() {
    _sub = _iap.purchaseStream.listen(
      _handle,
      onError: (Object e, StackTrace s) => _log.e('purchaseStream lỗi', e, s),
    );
    ref.onDispose(() => _sub?.cancel());
    final restored = _readLocal();
    _log.i('Khởi tạo: $restored');
    return restored;
  }

  Entitlement _readLocal() {
    final id = _prefs.getString(_kProduct);
    final exp = _prefs.getInt(_kExpires);
    if (id == null) return Entitlement.none;
    return Entitlement(
      productId: id,
      expiresAt: exp == null ? null : DateTime.fromMillisecondsSinceEpoch(exp),
    );
  }

  /// Gói Tết hết hạn sau mùng 10 Tết 2027; gói năm hết hạn sau 365 ngày.
  DateTime _expiryFor(String productId, DateTime purchasedAt) =>
      productId == AppConfig.instance.iapTetSeasonId
          ? DateTime(2027, 2, 17)
          : purchasedAt.add(const Duration(days: 365));

  Future<List<ProductDetails>> loadProducts() async {
    if (!await _iap.isAvailable()) {
      throw const AppException(
        ErrorCodes.purchaseFailed,
        'Cửa hàng chưa sẵn sàng trên máy này.',
      );
    }
    final res = await _iap.queryProductDetails(AppConfig.instance.iapProductIds);
    if (res.notFoundIDs.isNotEmpty) {
      _log.w('Không tìm thấy gói trên Store: ${res.notFoundIDs}');
    }
    _log.d('Gói: ${res.productDetails.map((p) => '${p.id}=${p.price}').join(', ')}');
    return res.productDetails;
  }

  Future<void> buy(ProductDetails product) async {
    _log.i('Mua ${product.id}');
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  Future<void> restore() async {
    _log.i('Khôi phục giao dịch');
    await _iap.restorePurchases();
  }

  Future<void> _handle(List<PurchaseDetails> list) async {
    for (final p in list) {
      _log.d('Giao dịch ${p.productID}: ${p.status}');
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final purchasedAt = DateTime.fromMillisecondsSinceEpoch(
            int.tryParse(p.transactionDate ?? '') ??
                DateTime.now().millisecondsSinceEpoch,
          );
          final ent = Entitlement(
            productId: p.productID,
            expiresAt: _expiryFor(p.productID, purchasedAt),
          );
          await _prefs.setString(_kProduct, p.productID);
          await _prefs.setInt(_kExpires, ent.expiresAt!.millisecondsSinceEpoch);
          state = ent;
          _log.i('Đã kích hoạt VIP: $ent');
          if (p.status == PurchaseStatus.purchased) {
            unawaited(AppAnalytics.purchaseSuccess(productId: p.productID));
          }
        case PurchaseStatus.error:
          _log.e('Mua lỗi: ${p.error}');
        case PurchaseStatus.canceled:
          _log.d('Người dùng hủy mua');
        case PurchaseStatus.pending:
          _log.d('Đang chờ thanh toán');
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }
}

final purchaseProvider = NotifierProvider<PurchaseService, Entitlement>(
  PurchaseService.new,
  name: 'purchaseProvider',
);

/// true nếu người dùng đang có VIP còn hạn.
final isVipProvider = Provider<bool>(
  (ref) => ref.watch(purchaseProvider).isActive,
  name: 'isVipProvider',
);
