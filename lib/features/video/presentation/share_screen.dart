// ============================================================================
// Màn 4 – Chia sẻ (dùng chung cho video và thiệp)
// ----------------------------------------------------------------------------
// Ảnh bìa nghiêng + "Video đã sẵn sàng", rồi mở bảng chia sẻ của hệ thống
// (TikTok, Facebook, Zalo... tự hiện nếu cài). Cuối màn là ô gợi ý quà (nếu
// bật giftShop) – đúng ngữ cảnh sau khi làm xong.
// File chia sẻ: video trong VideoDraft, hoặc ảnh thiệp truyền qua `extra`.
// ============================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/widgets/primary_button.dart';
import '../../banners/presentation/banner_slot.dart';
import '../../gifts/presentation/gift_strip.dart';
import '../../occasions/occasion.dart';
import '../../premium/data/purchase_service.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../../remote_config/domain/remote_app_config.dart';
import '../application/video_draft.dart';

class ShareScreen extends ConsumerWidget {
  const ShareScreen({super.key, this.filePath});

  /// Ảnh thiệp (nếu đến từ màn Sửa thiệp). null = dùng video trong VideoDraft.
  final String? filePath;

  static final _log = AppLogger.tag('Share');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardPath = filePath ?? (GoRouterState.of(context).extra as String?);
    final isCard = cardPath != null;
    final draft = ref.watch(videoDraftProvider);
    final path = cardPath ?? draft.output?.path;
    final giftsOn = ref.watch(featureOnProvider(FeatureKeys.giftShop));
    final hd = ref.watch(isVipProvider) || draft.unlockedHd;
    final occasionName = ref.watch(activeOccasionProvider)?.shortName ?? '';

    // "Đã lưu vào Thư viện ảnh · 0:42 · HD" (chỉ video mới có thời lượng/HD).
    final details = <String>['Đã lưu vào Thư viện ảnh'];
    if (!isCard) {
      final t = draft.template;
      if (t != null && draft.photos.isNotEmpty) {
        final s = (t.durationFor(draft.photos.length).inMilliseconds / 1000).round();
        details.add('${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}');
      }
      if (hd) details.add('HD');
    }

    Widget cover;
    if (isCard) {
      cover = Image.file(File(cardPath), fit: BoxFit.cover);
    } else if (draft.photos.isNotEmpty) {
      cover = AssetEntityImage(
        draft.photos.first,
        isOriginal: false,
        thumbnailSize: const ThumbnailSize(280, 496),
        fit: BoxFit.cover,
      );
    } else {
      cover = const ColoredBox(color: AppColors.surface);
    }

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => context.go(Routes.home),
                        style: IconButton.styleFrom(
                          fixedSize: const Size(44, 44),
                          backgroundColor: AppColors.ivory.withValues(alpha: 0.08),
                          foregroundColor: AppColors.ivory,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                    _TiltedCover(
                      cover: cover,
                      isCard: isCard,
                      caption: isCard ? null : draft.message,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isCard ? 'Thiệp đã sẵn sàng' : 'Video đã sẵn sàng',
                      textAlign: TextAlign.center,
                      style: AppTheme.display(30),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_rounded, size: 16, color: AppColors.success),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            details.join(' · '),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: 'Chia sẻ ngay',
                      icon: Icons.ios_share_rounded,
                      onPressed: path == null
                          ? null
                          : () async {
                              _log.i('Chia sẻ $path');
                              await SharePlus.instance.share(
                                ShareParams(files: [XFile(path)], text: 'Làm bằng TuKA'),
                              );
                            },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isCard
                          ? 'Gửi trực tiếp qua Zalo, Facebook hoặc Messenger cho người thân nhé.'
                          : 'Muốn nhạc đang thịnh hành? Chọn nhạc ngay trong TikTok hoặc Facebook khi đăng.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const Spacer(),
                    const BannerSlot(
                      placement: 'after_export',
                      padding: EdgeInsets.only(top: 20),
                    ),
                    if (giftsOn) ...[
                      const SizedBox(height: 24),
                      GiftStrip(
                        title: occasionName.isEmpty
                            ? 'Gửi kèm quà cho bố mẹ'
                            : 'Gửi kèm quà $occasionName cho bố mẹ',
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ảnh bìa nghiêng -4°, viền vàng, quầng sáng và vài ngôi sao trang trí.
class _TiltedCover extends StatelessWidget {
  const _TiltedCover({
    required this.cover,
    required this.isCard,
    this.caption,
  });

  final Widget cover;
  final bool isCard;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final cap = caption;
    final coverWidth = isCard ? 184.0 : 140.0;
    final coverHeight = isCard ? 230.0 : 248.0;
    return ExcludeSemantics(
      child: SizedBox(
        width: 260,
        height: 262,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              left: 20,
              right: 20,
              top: 10,
              bottom: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [accent.withValues(alpha: 0.30), accent.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            Positioned(left: 23, top: 49, child: Icon(Icons.auto_awesome, size: 22, color: accent)),
            Positioned(right: 24, top: 38, child: Icon(Icons.auto_awesome, size: 16, color: accent)),
            Positioned(right: 26, bottom: 30, child: Icon(Icons.auto_awesome, size: 20, color: accent)),
            const Positioned(left: 45, bottom: 69, child: _Dot(6)),
            const Positioned(right: 51, top: 115, child: _Dot(5)),
            const Positioned(left: 58, top: 126, child: _Dot(4)),
            Transform.rotate(
              angle: -4 * 3.1415926535 / 180,
              child: Container(
                width: coverWidth,
                height: coverHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x8C000000), blurRadius: 50, offset: Offset(0, 24)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.5),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      cover,
                      if (cap != null && cap.isNotEmpty) ...[
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0x99000000)],
                              stops: [0.6, 1],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Text(
                            cap,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.display(15),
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
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.size);

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.blossom.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
      );
}
