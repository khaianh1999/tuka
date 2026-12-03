// ============================================================================
// Màn 11 – Kho mẫu (tab "Mẫu")
// ----------------------------------------------------------------------------
// - Chip lọc theo dịp lễ (field `occasion` của mẫu; nhãn = `shortName` của dịp).
// - Thẻ lớn "Nổi bật tuần này" = mẫu đầu tiên có `isFeatured: true`.
// - Lưới 2 cột các mẫu còn lại. Kéo xuống để tải lại.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/storage_image.dart';
import '../occasions/occasion.dart';
import '../video/application/video_catalog.dart';
import '../video/domain/video_models.dart';
import 'template_card.dart';

/// Dịp lễ đang lọc; null = dịp đang chạy (hoặc dịp đầu tiên có mẫu).
final _occasionFilterProvider =
    StateProvider<String?>((ref) => null, name: 'templatesOccasion');

class TemplatesTab extends ConsumerWidget {
  const TemplatesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final occasions = ref.watch(occasionsProvider).valueOrNull ?? const <Occasion>[];
    final activeId = ref.watch(activeOccasionProvider)?.meta.id;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(videoTemplatesProvider.future),
        child: AsyncValueView<List<VideoTemplate>>(
          value: ref.watch(videoTemplatesProvider),
          tag: 'TemplatesTab',
          onRetry: () => ref.invalidate(videoTemplatesProvider),
          data: (all) {
            // Nhóm theo dịp; mẫu không gắn dịp nằm chung nhóm "".
            final ids = <String>[for (final t in all) t.meta.occasion ?? ''].toSet().toList();
            // shortName viết thường để ghép câu ("Mẫu cho tốt nghiệp"); trên chip
            // thì viết hoa chữ đầu cho đồng bộ với "Tết", "Valentine".
            String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
            String label(String id) {
              for (final o in occasions) {
                if (o.meta.id == id) return cap(o.shortName.isNotEmpty ? o.shortName : o.name);
              }
              return id.isEmpty ? 'Khác' : id;
            }

            final picked = ref.watch(_occasionFilterProvider);
            final current = picked != null && ids.contains(picked)
                ? picked
                : (ids.contains(activeId) ? activeId! : (ids.isEmpty ? '' : ids.first));
            final list = all.where((t) => (t.meta.occasion ?? '') == current).toList();
            final featured = list.where((t) => t.isFeatured).firstOrNull;
            final rest = [for (final t in list) if (t != featured) t];

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              children: [
                Text('Kho mẫu',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 32)),
                const SizedBox(height: 16),
                if (ids.isNotEmpty && !(ids.length == 1 && ids.first.isEmpty))
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final id in ids)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _Chip(
                              label: label(id),
                              selected: id == current,
                              onTap: () =>
                                  ref.read(_occasionFilterProvider.notifier).state = id,
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                if (featured != null) ...[
                  _FeaturedCard(template: featured),
                  const SizedBox(height: 12),
                ],
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 200,
                  ),
                  itemCount: rest.length,
                  itemBuilder: (_, i) => TemplateCard(template: rest[i]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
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
}

/// Thẻ ngang lớn: nhãn "NỔI BẬT TUẦN NÀY", tên, "16 ảnh · 0:50 · VIP".
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.template});
  final VideoTemplate template;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final t = template;
    return Semantics(
      button: true,
      label: 'Nổi bật tuần này: ${t.name}',
      child: GestureDetector(
        onTap: () => context.push(Routes.templateDetailOf(t.id)),
        child: SizedBox(
          height: 176,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                StorageImage(t.previewImage),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xD90A0403), Color(0x330A0403)],
                      stops: [0, 0.7],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('NỔI BẬT TUẦN NÀY',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 11 * 0.18,
                                color: accent,
                              )),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.name,
                                  style: AppTheme.display(26).copyWith(height: 1.05)),
                              const SizedBox(height: 4),
                              Text('${t.summaryLabel}${t.isPremium ? ' · VIP' : ''}',
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.textMuted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: accent.withValues(alpha: 0.3)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
