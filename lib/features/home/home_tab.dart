// ============================================================================
// Màn 1 – Trang chủ (theme theo dịp lễ đang chạy)
// ----------------------------------------------------------------------------
// Ảnh nền, nhãn, tiêu đề, đếm ngược đều lấy từ `occasions/{activeOccasion}`.
// Hai nút chính: Tạo video (-> mẫu đầu tiên) và Thiệp chúc Tết.
// Bản dev: nhấn giữ logo để mở Debug Panel.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/config/app_config.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/storage_image.dart';
import '../../core/widgets/tuka_wordmark.dart';
import '../banners/presentation/banner_slot.dart';
import '../occasions/occasion.dart';
import '../remote_config/data/remote_config_repository.dart';
import '../remote_config/domain/remote_app_config.dart';
import '../content/data/content_repository.dart';
import '../video/application/video_catalog.dart';
import '../video/domain/video_models.dart';
import 'home_shell.dart';
import 'template_card.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final occasion = ref.watch(activeOccasionProvider);
    // Chỉ mẫu của dịp đang chạy (+ mẫu quanh năm không gắn dịp).
    final activeId = ref.watch(activeOccasionProvider)?.meta.id;
    final templates = [
      for (final t in ref.watch(videoTemplatesProvider).valueOrNull ?? const <VideoTemplate>[])
        if (forOccasion(t.meta.occasion, activeId)) t,
    ];
    final cardsOn = ref.watch(featureOnProvider(FeatureKeys.greetingCards));
    final text = Theme.of(context).textTheme;
    final days = occasion?.daysLeft(ref.watch(appNowProvider));
    final accent = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    // "Tết" -> "Tạo video Tết", "Thiệp chúc Tết", "Mẫu cho Tết".
    final short = occasion?.shortName ?? '';
    String withShort(String base) => short.isEmpty ? base : '$base $short';

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 410,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (occasion?.heroImage != null) StorageImage(occasion!.heroImage!),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [bg.withValues(alpha: 0.55), bg.withValues(alpha: 0), bg],
                      stops: const [0, 0.3, 1],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onLongPress: AppConfig.instance.enableDebugPanel
                                  ? () => context.push(Routes.debug)
                                  : null,
                              child: const TukaWordmark(),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Cài đặt',
                              onPressed: () => context.push(Routes.settings),
                              icon: const Icon(Icons.person_outline_rounded),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (occasion != null) ...[
                          _Eyebrow(occasion.eyebrow, color: accent),
                          const SizedBox(height: 14),
                          _Headline(occasion, accent: accent, style: text.displaySmall),
                          if (days != null) ...[
                            const SizedBox(height: 14),
                            _Countdown(days: days, label: occasion.countdownLabel ?? ''),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: PrimaryButton(
                    label: withShort('Tạo video'),
                    icon: Icons.movie_creation_outlined,
                    onPressed: templates.isEmpty
                        ? null
                        : () => context.push(Routes.templateDetailOf(templates.first.id)),
                  ),
                ),
                if (cardsOn) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: SecondaryButton(
                      label: short.isEmpty ? 'Thiệp chúc mừng' : 'Thiệp chúc $short',
                      icon: Icons.style_outlined,
                      onPressed: () => context.push(Routes.cardGallery),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: BannerSlot(
            placement: 'home',
            padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
          sliver: SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(short.isEmpty ? 'Mẫu nổi bật' : 'Mẫu cho $short',
                      style: text.headlineSmall?.copyWith(fontSize: 21)),
                ),
                if (templates.length > 3)
                  TextButton(
                    onPressed: () => ref.read(homeTabIndexProvider.notifier).state = 1,
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    child: Text('Tất cả ${templates.length}'),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 196,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(width: 158, child: TemplateCard(template: templates[i])),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

/// Gạch ngang màu nhấn + nhãn chữ hoa giãn rộng: "—  TẾT ĐINH MÙI · 2027".
class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.label, {required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(width: 24, height: 1, color: color),
          const SizedBox(width: 10),
          Flexible(
            child: Text(label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 12 * 0.18,
                  color: color,
                )),
          ),
        ],
      );
}

/// Tiêu đề có chữ in nghiêng màu nhấn theo `headlineAccent` của dịp lễ.
class _Headline extends StatelessWidget {
  const _Headline(this.occasion, {required this.accent, this.style});
  final Occasion occasion;
  final Color accent;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final h = occasion.headline;
    final a = occasion.headlineAccent;
    final at = (a == null || a.isEmpty) ? -1 : h.indexOf(a);
    final base = style?.copyWith(height: 1.08, letterSpacing: -0.7);
    if (at < 0) return Text(h, style: base);
    return Text.rich(
      TextSpan(style: base, children: [
        TextSpan(text: h.substring(0, at)),
        TextSpan(
          text: a,
          style: TextStyle(fontStyle: FontStyle.italic, color: accent),
        ),
        TextSpan(text: h.substring(at + a!.length)),
      ]),
    );
  }
}

/// Ô số ngày + nhãn: [ 67 ngày ]  nữa là mùng 1 Tết
class _Countdown extends StatelessWidget {
  const _Countdown({required this.days, required this.label});
  final int days;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$days ngày $label',
        excludeSemantics: true,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.ivory.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.ivory.withValues(alpha: 0.12)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$days',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ivory,
                        fontFeatures: [FontFeature.tabularFigures()],
                      )),
                  const SizedBox(width: 4),
                  const Text('ngày', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
            ),
          ],
        ),
      );
}
