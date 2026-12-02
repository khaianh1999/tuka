// ============================================================================
// Màn 7 – Chi tiết mẫu video
// Ảnh xem trước, thông số, mô tả; nút "Dùng mẫu này" -> khởi tạo VideoDraft
// rồi sang màn chọn ảnh. Mẫu VIP mà chưa có VIP -> mở màn Gói VIP.
// ============================================================================

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/storage_image.dart';
import '../../occasions/occasion.dart';
import '../../premium/data/purchase_service.dart';
import '../application/video_catalog.dart';
import '../application/video_draft.dart';
import '../domain/video_models.dart';

class TemplateDetailScreen extends ConsumerWidget {
  const TemplateDetailScreen({super.key, required this.id});

  final String id;

  static const _heroHeight = 480.0;

  /// Nội dung bắt đầu đè lên phần dưới ảnh (thiết kế: top 388 / ảnh 480).
  static const _contentTop = 388.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(videoTemplateByIdProvider(id));
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Mẫu này hiện không còn.')),
      );
    }
    final isVip = ref.watch(isVipProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final occasions = ref.watch(occasionsProvider).valueOrNull ?? const <Occasion>[];
    final shortName = occasions
            .where((o) => o.meta.id == t.meta.occasion)
            .map((o) => o.shortName)
            .firstOrNull ??
        '';
    final eyebrow = [
      shortName.isEmpty ? 'MẪU' : 'MẪU ${shortName.toUpperCase()}',
      t.isPremium ? 'VIP' : 'MIỄN PHÍ',
    ].join(' · ');

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Stack(
                    children: [
                      SizedBox(
                        height: _heroHeight,
                        width: double.infinity,
                        child: StorageImage(
                          t.previewImage,
                          semanticLabel: 'Xem trước mẫu ${t.name}',
                        ),
                      ),
                      const _HeroFade(height: _heroHeight),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, _contentTop, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              eyebrow,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 12 * 0.18,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              t.name,
                              style: AppTheme.display(38).copyWith(height: 1),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _Chip('${t.minPhotos}–${t.maxPhotos} ảnh'),
                                _Chip(_durationLabel(t)),
                                const _Chip('Dọc 9:16'),
                                if (t.defaultMusicId != null) const _Chip('Nhạc nền đi kèm'),
                              ],
                            ),
                            if (t.description.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                t.description,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.55,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 30),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: _ArrowCta(
                    label: 'Dùng mẫu này',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      if (t.isPremium && !isVip) {
                        context.push(Routes.paywall);
                        return;
                      }
                      ref.read(videoDraftProvider.notifier).start(t);
                      context.push(Routes.pickPhotos);
                    },
                  ),
                ),
              ),
            ],
          ),
          // Nút quay lại kính mờ, cố định ở góc trên.
          Positioned(
            left: 16,
            top: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: _GlassIconButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Quay lại',
                  onPressed: () => context.pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Thời lượng với số ảnh tiêu biểu, vd "0:45" (cùng cách làm tròn với summaryLabel).
  static String _durationLabel(VideoTemplate t) {
    final total = (t.durationFor(t.typicalPhotos).inMilliseconds / 1000).round();
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }
}

class _HeroFade extends StatelessWidget {
  const _HeroFade({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              bg.withValues(alpha: 0.45),
              bg.withValues(alpha: 0),
              bg.withValues(alpha: 0),
              bg,
            ],
            stops: const [0, 0.25, 0.6, 1],
          ),
        ),
      ),
    );
  }
}

/// Nút tròn 44 kính mờ trên ảnh (thiết kế: nền lacquer 40%, blur 16, viền ivory 18%).
class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          excludeSemantics: true,
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Material(
                color: AppColors.lacquer.withValues(alpha: 0.4),
                shape: CircleBorder(
                  side: BorderSide(color: AppColors.ivory.withValues(alpha: 0.18)),
                ),
                child: InkWell(
                  onTap: onPressed,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(icon, size: 26, color: AppColors.ivory),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.ivory.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.ivory.withValues(alpha: 0.12)),
        ),
        // widthFactor: 1 -> chip chỉ rộng bằng chữ (alignment sẽ làm nó giãn hết hàng).
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.ivory,
            ),
          ),
        ),
      );
}

/// Nút chính kiểu thiết kế: chữ bên trái, vòng tròn tối chứa mũi tên bên phải.
class _ArrowCta extends StatelessWidget {
  const _ArrowCta({required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: enabled ? accent : accent.withValues(alpha: 0.5),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onGold,
                        ),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.onGold,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 18, color: accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
