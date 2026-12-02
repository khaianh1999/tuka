// ============================================================================
// BannerSlot – khối hiển thị banner động theo vị trí ("home" | "after_export")
// Trả về SizedBox.shrink() nếu Firestore chưa có banner ở vị trí này.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/widgets/storage_image.dart';
import '../data/banner_repository.dart';
import '../domain/app_banner.dart';

class BannerSlot extends ConsumerWidget {
  const BannerSlot({
    super.key,
    required this.placement,
    this.padding = EdgeInsets.zero,
  });

  final String placement;
  final EdgeInsetsGeometry padding;

  static final _log = AppLogger.tag('Banners');

  Future<void> _open(BuildContext context, AppBanner b) async {
    final route = b.actionRoute;
    if (route != null && route.isNotEmpty) {
      context.push(route);
      return;
    }
    final url = b.actionUrl;
    if (url != null && url.isNotEmpty) {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) _log.w('Không mở được banner URL: $url');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(bannersByPlacementProvider(placement));
    if (list.isEmpty) return const SizedBox.shrink();

    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: padding,
      child: Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _BannerCard(
              banner: list[i],
              accent: accent,
              onTap: () => _open(context, list[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.banner,
    required this.accent,
    required this.onTap,
  });

  final AppBanner banner;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasAction =
        (banner.actionRoute?.isNotEmpty ?? false) || (banner.actionUrl?.isNotEmpty ?? false);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accent.withValues(alpha: 0.28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasAction ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (banner.image.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: StorageImage(banner.image),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (banner.badge.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          banner.badge,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onGold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      banner.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ivory,
                      ),
                    ),
                    if (banner.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        banner.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasAction) ...[
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: accent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
