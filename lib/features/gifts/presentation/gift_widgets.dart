// ============================================================================
// GiftCard – thẻ một món quà (dùng ở gian hàng và dải gợi ý)
// Nhãn "Tài trợ" bắt buộc hiện khi isSponsored = true (tài liệu mục 9).
// ============================================================================

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/storage_image.dart';
import '../data/gift_repository.dart';
import '../domain/gift.dart';

class GiftCard extends StatelessWidget {
  const GiftCard({super.key, required this.gift, required this.placement});

  final Gift gift;

  /// Vị trí hiển thị, ghi vào Analytics: "shop" | "after_export".
  final String placement;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: '${gift.name}, ${gift.displayPrice}, mở trên sàn',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openGift(gift, placement: placement),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StorageImage(gift.image),
                    if (gift.badge.isNotEmpty || gift.discountPercent > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            gift.badge.isNotEmpty ? gift.badge : '-${gift.discountPercent}%',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onGold,
                            ),
                          ),
                        ),
                      ),
                    if (gift.isSponsored)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xE6FFFAF2),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Text('Tài trợ',
                              style: TextStyle(fontSize: 10, color: Color(0xFF3A2A20))),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(gift.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(gift.shop,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            GiftPrice(gift: gift, color: accent),
          ],
        ),
      ),
    );
  }
}

/// Giá bán + giá gốc gạch ngang (nếu có giảm).
class GiftPrice extends StatelessWidget {
  const GiftPrice({super.key, required this.gift, required this.color, this.fontSize = 14});
  final Gift gift;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final old = gift.displayOldPrice;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 6,
      children: [
        Text(gift.displayPrice,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color)),
        if (old != null)
          Text(old,
              style: TextStyle(
                fontSize: fontSize - 2,
                color: AppColors.textMuted,
                decoration: TextDecoration.lineThrough,
                decorationColor: AppColors.textMuted,
              )),
      ],
    );
  }
}

