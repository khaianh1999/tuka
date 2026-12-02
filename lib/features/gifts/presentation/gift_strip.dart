// ============================================================================
// GiftStrip – ô 2–4 món quà gợi ý, đặt sau khi xuất video/thiệp
// (vị trí có tỷ lệ bấm cao nhất theo tài liệu mục 2).
// Thẻ nền tối bo 24: tiêu đề serif + nhãn "Tài trợ" (khi có món tài trợ),
// lưới 2 cột, mỗi món = ảnh vuông 60 + tên / shop / giá.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/storage_image.dart';
import '../data/gift_repository.dart';
import '../domain/gift.dart';
import 'gift_widgets.dart';

class GiftStrip extends ConsumerWidget {
  const GiftStrip({super.key, required this.title, this.maxItems = 4});

  final String title;
  final int maxItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gifts = ref.watch(giftsProvider).valueOrNull ?? const [];
    if (gifts.isEmpty) return const SizedBox.shrink();
    final shown = gifts.take(maxItems).toList();
    final accent = Theme.of(context).colorScheme.primary;
    final anySponsored = shown.any((g) => g.isSponsored);

    final rows = <Widget>[];
    for (var i = 0; i < shown.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      rows.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _GiftTile(gift: shown[i])),
          const SizedBox(width: 12),
          Expanded(
            child: i + 1 < shown.length
                ? _GiftTile(gift: shown[i + 1])
                : const SizedBox.shrink(),
          ),
        ],
      ));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: AppTheme.display(18)),
                ),
              ),
              if (anySponsored)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.ivory.withValues(alpha: 0.18)),
                  ),
                  child: const Text('Tài trợ',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ...rows,
        ],
      ),
    );
  }
}

/// Một món quà gọn: ảnh 60x60 bo 14 + tên / shop / giá.
class _GiftTile extends StatelessWidget {
  const _GiftTile({required this.gift});

  final Gift gift;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: '${gift.name}, ${gift.shop}, ${gift.displayPrice}'
          '${gift.isSponsored ? ', tài trợ' : ''}, mở trên sàn',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => openGift(gift, placement: 'after_export'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 60, height: 60, child: StorageImage(gift.image)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(gift.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(gift.shop,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 2),
                    GiftPrice(gift: gift, color: accent, fontSize: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
