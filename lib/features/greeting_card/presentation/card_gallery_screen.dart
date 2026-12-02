// ============================================================================
// Màn 16 – Chọn mẫu thiệp chúc Tết
// Lưới 2 cột, mỗi thẻ là bản xem trước thật của mẫu (CardCanvas chỉ đọc).
// Mẫu VIP khi chưa có VIP -> mở màn Gói VIP.
// Công tắc từ xa: config/app.features.greetingCards.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../occasions/occasion.dart';
import '../../premium/data/purchase_service.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../../remote_config/domain/remote_app_config.dart';
import '../application/card_editor_controller.dart';
import '../data/font_service.dart';
import '../data/greeting_repository.dart';
import '../domain/card_layout.dart';
import '../domain/greeting_models.dart';
import 'widgets/card_canvas.dart';

/// Chip lọc đang chọn ('' = Tất cả).
final _cardTagProvider = StateProvider.autoDispose<String>((ref) => '', name: 'cardTag');

class CardGalleryScreen extends ConsumerWidget {
  const CardGalleryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    if (!ref.watch(featureOnProvider(FeatureKeys.greetingCards))) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Thiệp chúc Tết đang bảo trì, bạn quay lại sau nhé.')),
      );
    }
    final couplets = ref.watch(coupletsProvider).valueOrNull ?? const [];
    final isVip = ref.watch(isVipProvider);
    // Vẽ lại thumbnail khi font thư pháp tải xong.
    ref.watch(cardFontsReadyProvider);
    final tag = ref.watch(_cardTagProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(),
      body: AsyncValueView<List<GreetingTemplate>>(
        value: ref.watch(greetingTemplatesProvider),
        tag: 'CardGallery',
        onRetry: () => ref.invalidate(greetingTemplatesProvider),
        data: (allTemplates) {
          final occasion = ref.watch(activeOccasionProvider);
          final all = [
            for (final t in allTemplates)
              if (forOccasion(t.meta.occasion, occasion?.meta.id)) t,
          ];
          final short = occasion?.shortName ?? '';
          final hasCouplet = all.any((t) => t.coupletId != null);
          final tags = <String>{for (final t in all) ...t.tags}.toList();
          final templates = tag.isEmpty ? all : all.where((t) => t.tags.contains(tag)).toList();
          return ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Text(short.isEmpty ? 'Thiệp chúc mừng' : 'Thiệp chúc $short',
                style: text.headlineMedium),
            const SizedBox(height: 6),
            Text(
                hasCouplet
                    ? 'Có sẵn câu đối và lời chúc. Sửa chữ, kéo vị trí, lưu ảnh trong 30 giây.'
                    : 'Có sẵn lời chúc và font thư pháp. Sửa chữ, kéo vị trí, lưu ảnh trong 30 giây.',
                style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            if (tags.isNotEmpty) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final t in ['', ...tags])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _TagChip(
                          label: t.isEmpty ? 'Tất cả' : t,
                          selected: t == tag,
                          accent: accent,
                          onTap: () => ref.read(_cardTagProvider.notifier).state = t,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 18,
                childAspectRatio: 0.68,
              ),
              itemCount: templates.length,
              itemBuilder: (_, i) {
                final t = templates[i];
                final preview = CardEditorState(
                  template: t,
                  elements: {
                    for (final e in t.elements)
                      e.key: ElementState(
                        text: e.text,
                        pos: CardPosition(e.x, e.y),
                        font: e.font,
                      ),
                  },
                  selectedKey: null,
                  coupletId: t.coupletId,
                );
                Couplet? couplet;
                for (final c in couplets) {
                  if (c.id == t.coupletId) couplet = c;
                }
                return InkWell(
                  onTap: () => (t.isPremium && !isVip)
                      ? context.push(Routes.paywall)
                      : context.push(Routes.cardEditorOf(t.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: CardCanvas(
                              state: preview,
                              couplet: couplet,
                              showWatermark: !isVip,
                            ),
                          ),
                          if (t.isPremium)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text('VIP',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: AppColors.onGold,
                                    )),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(t.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          Text(t.isPremium ? 'VIP' : 'Miễn phí', style: text.bodySmall),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
        },
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? accent : AppColors.ivory.withValues(alpha: 0.06),
          shape: StadiumBorder(
            side: selected
                ? BorderSide.none
                : BorderSide(color: AppColors.ivory.withValues(alpha: 0.12)),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              child: Text(label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.onGold : AppColors.ivory,
                  )),
            ),
          ),
        ),
      );
}
