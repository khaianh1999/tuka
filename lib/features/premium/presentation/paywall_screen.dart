// ============================================================================
// Màn 14 – Gói VIP
// ----------------------------------------------------------------------------
// Giá hiển thị lấy TỪ STORE (đúng tiền tệ, thuế) – không ghi cứng trong code.
// Có đủ: Khôi phục giao dịch, Điều khoản, Quyền riêng tư (Apple yêu cầu).
// Mua xong -> purchaseProvider đổi state -> isVipProvider = true -> tự đóng.
// Bố cục: ảnh hero của dịp lễ phía trên, 2 thẻ gói cạnh nhau, nút ở đáy.
// ============================================================================

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/analytics/app_analytics.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/storage_image.dart';
import '../../occasions/occasion.dart';
import '../data/purchase_service.dart';

final _productsProvider = FutureProvider.autoDispose<List<ProductDetails>>(
  (ref) => ref.read(purchaseProvider.notifier).loadProducts(),
);

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  String? _selectedId = AppConfig.instance.iapTetSeasonId;

  @override
  void initState() {
    super.initState();
    unawaited(AppAnalytics.paywallView());
  }

  static String _nameOf(ProductDetails p) => p.title.split('(').first.trim();

  /// Ghi chú dưới giá: khớp hạn dùng trong PurchaseService._expiryFor.
  static String _noteOf(ProductDetails p) {
    final cfg = AppConfig.instance;
    if (p.id == cfg.iapTetSeasonId) return 'Dùng đến hết mùng 10 Tết, trả một lần';
    if (p.id == cfg.iapYearlyId) return 'Mọi dịp lễ trong 12 tháng, trả một lần';
    return p.description;
  }

  Future<void> _buy(ProductDetails p) async {
    try {
      await ref.read(purchaseProvider.notifier).buy(p);
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.userMessage)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(isVipProvider, (_, vip) {
      if (vip && context.mounted) context.pop();
    });
    final accent = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final hero = ref.watch(activeOccasionProvider)?.heroImage;
    final productsValue = ref.watch(_productsProvider);
    final cfg = AppConfig.instance;
    // Gói Tết trước, gói năm sau (giống bản thiết kế).
    final products = [...?productsValue.valueOrNull]..sort((a, b) {
        int rank(ProductDetails p) => p.id == cfg.iapTetSeasonId
            ? 0
            : p.id == cfg.iapYearlyId
                ? 1
                : 2;
        return rank(a).compareTo(rank(b));
      });
    final selected = products.where((e) => e.id == _selectedId).firstOrNull;
    const benefits = [
      'Xuất HD, không watermark',
      'Mở toàn bộ mẫu Tết',
      'Không quảng cáo',
      'Gói năm: mẫu mới cho mọi dịp lễ',
    ];
    const muted = TextStyle(fontSize: 12, color: AppColors.textMuted);

    return Scaffold(
      body: Stack(
        children: [
          // Ảnh hero của dịp lễ + lớp mờ dần về nền.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 320,
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hero != null) StorageImage(hero),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [bg.withValues(alpha: 0.30), bg.withValues(alpha: 0), bg],
                        stops: const [0, 0.3, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 166, 20, 12),
                    children: [
                      Row(children: [
                        Container(width: 24, height: 1, color: accent),
                        const SizedBox(width: 10),
                        Text('TUKA VIP',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 2.2,
                              color: accent,
                            )),
                      ]),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        child: Text.rich(
                          TextSpan(children: [
                            const TextSpan(text: 'Video Tết đẹp nhất, '),
                            TextSpan(
                              text: 'không watermark.',
                              style: AppTheme.display(31,
                                  style: FontStyle.italic, color: accent),
                            ),
                          ]),
                          style: AppTheme.display(31),
                        ),
                      ),
                      const SizedBox(height: 18),
                      for (final b in benefits)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(children: [
                            Icon(Icons.check_rounded, color: accent, size: 20),
                            const SizedBox(width: 12),
                            Expanded(child: Text(b, style: const TextStyle(fontSize: 14))),
                          ]),
                        ),
                      const SizedBox(height: 18),
                      AsyncValueView<List<ProductDetails>>(
                        value: productsValue,
                        tag: 'Paywall',
                        onRetry: () => ref.invalidate(_productsProvider),
                        data: (_) => Semantics(
                          label: 'Chọn gói',
                          container: true,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < products.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 12),
                                  Expanded(
                                    child: _PlanCard(
                                      name: _nameOf(products[i]),
                                      price: products[i].price,
                                      note: _noteOf(products[i]),
                                      best: products[i].id == cfg.iapYearlyId,
                                      selected: products[i].id == _selectedId,
                                      onTap: () =>
                                          setState(() => _selectedId = products[i].id),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: selected == null
                            ? 'Tiếp tục'
                            : 'Tiếp tục với ${_nameOf(selected)}',
                        onPressed: selected == null ? null : () => _buy(selected),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 4,
                        children: [
                          _FooterLink(
                            label: 'Khôi phục giao dịch',
                            style: muted,
                            onPressed: () => ref.read(purchaseProvider.notifier).restore(),
                          ),
                          _FooterLink(
                            label: 'Điều khoản',
                            style: muted,
                            onPressed: () => context.push(Routes.terms),
                          ),
                          _FooterLink(
                            label: 'Quyền riêng tư',
                            style: muted,
                            onPressed: () => context.push(Routes.privacy),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Nút đóng kính mờ góc phải.
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 16, 0),
                child: Tooltip(
                  message: 'Đóng',
                  child: Semantics(
                    button: true,
                    label: 'Đóng',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => context.pop(),
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x66120807),
                              border: Border.all(
                                  color: AppColors.ivory.withValues(alpha: 0.18)),
                            ),
                            child: const Icon(Icons.close_rounded,
                                size: 20, color: AppColors.ivory),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ một gói: tên, giá (serif), ghi chú; đang chọn = viền nhấn + nền nhấn 10%.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.name,
    required this.price,
    required this.note,
    required this.best,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String price;
  final String note;
  final bool best;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$name, $price, $note${best ? ', đáng giá nhất' : ''}',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: selected ? accent.withValues(alpha: 0.10) : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: selected
                  ? BorderSide(color: accent, width: 1.5)
                  : BorderSide(color: AppColors.ivory.withValues(alpha: 0.12)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 122),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          )),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(price, style: AppTheme.display(24)),
                      ),
                      const SizedBox(height: 4),
                      Text(note,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.textMuted,
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (best)
            Positioned(
              top: -10,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('ĐÁNG GIÁ NHẤT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.onGold,
                    )),
              ),
            ),
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.style, required this.onPressed});

  final String label;
  final TextStyle style;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          foregroundColor: AppColors.textMuted,
          textStyle: style.copyWith(
            decoration: TextDecoration.underline,
            decorationColor: AppColors.textMuted,
          ),
        ),
        child: Text(label),
      );
}
