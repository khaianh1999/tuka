// ============================================================================
// TemplateCard – thẻ mẫu video (ảnh tràn, tên chữ có chân, nhãn VIP)
// Dùng ở Trang chủ và tab Mẫu.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/storage_image.dart';
import '../video/domain/video_models.dart';

class TemplateCard extends StatelessWidget {
  const TemplateCard({super.key, required this.template});

  final VideoTemplate template;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final t = template;
    return Semantics(
      button: true,
      label: 'Mẫu ${t.name}${t.isPremium ? ', VIP' : ''}',
      child: GestureDetector(
        onTap: () => context.push(Routes.templateDetailOf(t.id)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              StorageImage(t.previewImage),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xE00A0403)],
                    stops: [0.45, 1],
                  ),
                ),
              ),
              if (t.isPremium)
                Positioned(
                  top: 10,
                  right: 10,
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
                          color: AppColors.onGold,
                        )),
                  ),
                ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name, style: AppTheme.display(19)),
                    Text(t.summaryLabel,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
              // Viền 1px màu nhấn 22% như bản thiết kế.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accent.withValues(alpha: 0.22)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
