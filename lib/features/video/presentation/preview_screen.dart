// ============================================================================
// Màn 3 – Xem trước và xuất
// ----------------------------------------------------------------------------
// - Phát video vừa dựng (video_player), khung lớn bo 28 có lớp phủ: nút quay
//   lại, nút phát/tạm dừng, tên mẫu + lời chúc, thanh tiến trình.
// - "Xuất video HD" : VIP -> lưu ngay; chưa VIP -> mở màn Gói VIP.
// - "Xem 1 quảng cáo để mở bản HD": xem đủ -> unlockHd() -> dựng lại bản sạch.
// - "Xuất bản thường, có watermark": lưu bản hiện tại.
// Lưu = ghi vào thư viện ảnh (PhotoManager.editor.saveVideo) rồi sang Chia sẻ.
// ============================================================================

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/analytics/app_analytics.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/widgets/primary_button.dart';
import '../../ads/interstitial_ad_service.dart';
import '../../ads/rewarded_ad_service.dart';
import '../../my_creations/data/creations_repository.dart';
import '../../premium/data/purchase_service.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../../remote_config/domain/remote_app_config.dart';
import '../application/video_draft.dart';

/// Gói Tết lấy từ Store để ghi giá dưới nút "Xuất video HD".
/// Store chưa sẵn sàng / lỗi -> null, nút chỉ ghi "Không watermark".
final _tetProductProvider = FutureProvider.autoDispose<ProductDetails?>((ref) async {
  try {
    final list = await ref.read(purchaseProvider.notifier).loadProducts();
    return list.where((p) => p.id == AppConfig.instance.iapTetSeasonId).firstOrNull;
  } catch (_) {
    return null;
  }
});

class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key});

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  static final _log = AppLogger.tag('Preview');
  VideoPlayerController? _player;
  bool _saving = false;
  String? _playerError;

  @override
  void initState() {
    super.initState();
    final out = ref.read(videoDraftProvider).output;
    if (out == null) {
      _playerError = 'Không tìm thấy file video xem trước.';
    } else {
      final player = VideoPlayerController.file(out);
      _player = player;
      unawaited(player.initialize().then((_) async {
        if (mounted) setState(() {});
        await player.setLooping(true);
        await player.play();
      }).catchError((Object e, StackTrace s) {
        _log.e('Không phát được video xem trước', e, s);
        if (mounted) {
          setState(() => _playerError = 'Không phát được video xem trước. Bạn thử dựng lại nhé.');
        }
      }));
    }
    unawaited(ref.read(rewardedAdServiceProvider).preload());
    if (_interstitialAllowed) {
      unawaited(ref.read(interstitialAdServiceProvider).preload());
    }
  }

  /// Quảng cáo xen kẽ chỉ cho bản miễn phí chưa mở HD, khi công tắc từ xa bật.
  bool get _interstitialAllowed =>
      ref.read(featureOnProvider(FeatureKeys.interstitialAd)) &&
      !ref.read(isVipProvider) &&
      !ref.read(videoDraftProvider).unlockedHd;

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final draft = ref.read(videoDraftProvider);
    final out = draft.output;
    if (out == null) return;
    setState(() => _saving = true);
    try {
      await PhotoManager.editor.saveVideo(out, title: 'TuKA');
      _log.i('Đã lưu video vào thư viện: ${out.path}');

      final hd = ref.read(isVipProvider) || draft.unlockedHd;
      final t = draft.template;
      final durationSec = t == null || draft.photos.isEmpty
          ? (_player?.value.duration.inSeconds ?? 0)
          : (t.durationFor(draft.photos.length).inMilliseconds / 1000).round();
      Uint8List? thumb;
      if (draft.photos.isNotEmpty) {
        try {
          thumb = await draft.photos.first.thumbnailDataWithSize(
            const ThumbnailSize(400, 712),
          );
        } catch (_) {}
      }
      await ref.read(myCreationsProvider.notifier).saveVideo(
            sourceVideo: out,
            title: draft.message,
            templateName: t?.name ?? 'TuKA',
            durationSeconds: durationSec,
            isHd: hd,
            thumbnailBytes: thumb,
          );
      unawaited(AppAnalytics.videoExported(
        templateId: t?.id ?? 'unknown',
        isHd: hd,
      ));

      // Video đã lưu xong rồi mới hiện quảng cáo, không chặn việc lưu.
      if (_interstitialAllowed) {
        await ref.read(interstitialAdServiceProvider).showIfReady();
      }
      if (mounted) context.pushReplacement(Routes.share);
    } catch (e, s) {
      _log.e('Lưu video lỗi', e, s);
      _snack('Không lưu được video vào máy. Kiểm tra quyền ảnh nhé.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _watchAdForHd() async {
    try {
      final ok = await ref.read(rewardedAdServiceProvider).showForReward();
      if (!ok) return _snack('Xem hết quảng cáo để mở bản HD nhé.');
      ref.read(videoDraftProvider.notifier).unlockHd();
      if (mounted) context.pushReplacement(Routes.rendering); // dựng lại bản sạch
    } on AppException catch (e) {
      _snack(e.userMessage);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _togglePlay() {
    final p = _player;
    if (p == null || !p.value.isInitialized) return;
    p.value.isPlaying ? p.pause() : p.play();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(videoDraftProvider);
    final isVip = ref.watch(isVipProvider);
    final adsOn = ref.watch(featureOnProvider(FeatureKeys.rewardedAd));
    final hd = isVip || draft.unlockedHd;
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
          child: Column(
            children: [
              Expanded(child: _buildPlayerCard(draft, accent)),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    if (hd)
                      PrimaryButton(
                        label: 'Lưu video HD',
                        icon: Icons.download_rounded,
                        loading: _saving,
                        onPressed: _save,
                      )
                    else ...[
                      _ExportHdButton(
                        subtitle: _hdSubtitle(ref.watch(_tetProductProvider).valueOrNull),
                        onPressed: () => context.push(Routes.paywall),
                      ),
                      if (adsOn) ...[
                        const SizedBox(height: 10),
                        SecondaryButton(
                          label: 'Xem 1 quảng cáo để mở bản HD',
                          icon: Icons.smart_display_outlined,
                          onPressed: _watchAdForHd,
                        ),
                      ],
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (!hd)
                          Flexible(
                            child: TextButton(
                              onPressed: _saving ? null : _save,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                foregroundColor: AppColors.textMuted,
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                  decorationColor: AppColors.textMuted,
                                ),
                              ),
                              child: const Text('Xuất bản thường, có watermark'),
                            ),
                          ),
                        const Spacer(),
                        const Icon(Icons.lock_outline_rounded,
                            size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        const Text('Dựng ngay trên máy',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _hdSubtitle(ProductDetails? tet) {
    if (tet == null) return 'Không watermark';
    final name = tet.title.split('(').first.trim();
    return 'Không watermark · $name ${tet.price}';
  }

  Widget _buildPlayerCard(VideoDraft draft, Color accent) {
    final p = _player;
    final ready = p != null && p.value.isInitialized;
    final templateName = draft.template?.name;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
        boxShadow: const [
          BoxShadow(color: Color(0x80000000), blurRadius: 60, offset: Offset(0, 30)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.surface),
            if (ready)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: p.value.size.width,
                  height: p.value.size.height,
                  child: VideoPlayer(p),
                ),
              )
            else if (_playerError != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 40, color: AppColors.danger),
                      const SizedBox(height: 12),
                      Text(
                        _playerError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () => context.pushReplacement(Routes.rendering),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Dựng lại'),
                      ),
                    ],
                  ),
                ),
              )
            else
              const Center(child: CircularProgressIndicator()),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x730A0403),
                      Color(0x000A0403),
                      Color(0x000A0403),
                      Color(0xD90A0403),
                    ],
                    stops: [0, 0.22, 0.55, 1],
                  ),
                ),
              ),
            ),
            // Chạm vào video để phát / tạm dừng.
            if (ready)
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: p,
                builder: (_, v, __) => Semantics(
                  button: true,
                  label: v.isPlaying ? 'Tạm dừng video' : 'Phát video',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _togglePlay,
                    child: Align(
                      alignment: const Alignment(0, -0.08),
                      child: AnimatedOpacity(
                        opacity: v.isPlaying ? 0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: const _GlassCircle(
                          size: 68,
                          borderAlpha: 0.35,
                          child: Icon(Icons.play_arrow_rounded,
                              size: 34, color: AppColors.ivory),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 12,
              top: 12,
              child: Tooltip(
                message: 'Quay lại',
                child: Semantics(
                  button: true,
                  label: 'Quay lại',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => context.pop(),
                    child: const _GlassCircle(
                      size: 44,
                      child: Icon(Icons.chevron_left_rounded,
                          size: 26, color: AppColors.ivory),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 18,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (templateName != null && templateName.isNotEmpty)
                    Text(
                      'MẪU ${templateName.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        color: accent,
                      ),
                    ),
                  if (draft.message.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      draft.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(30),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (ready) _ProgressBar(player: p, accent: accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nút tròn kính mờ trên video (quay lại, phát).
class _GlassCircle extends StatelessWidget {
  const _GlassCircle({required this.size, required this.child, this.borderAlpha = 0.18});

  final double size;
  final double borderAlpha;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x66120807),
            border: Border.all(color: AppColors.ivory.withValues(alpha: borderAlpha)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Thanh tiến trình mảnh + thời gian; kéo / chạm để tua.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.player, required this.accent});

  final VideoPlayerController player;
  final Color accent;

  static String _fmt(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: player,
      builder: (_, v, __) {
        final total = v.duration.inMilliseconds;
        final frac = total <= 0
            ? 0.0
            : (v.position.inMilliseconds / total).clamp(0.0, 1.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (_, c) {
                void seek(double dx) {
                  if (total <= 0) return;
                  final f = (dx / c.maxWidth).clamp(0.0, 1.0);
                  player.seekTo(Duration(milliseconds: (total * f).round()));
                }

                return Semantics(
                  label: 'Tiến trình video',
                  value: '${_fmt(v.position)} trên ${_fmt(v.duration)}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => seek(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
                    child: SizedBox(
                      height: 20,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.ivory.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Container(
                            width: c.maxWidth * frac,
                            height: 3,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Positioned(
                            left: c.maxWidth * frac - 6,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: const BoxDecoration(
                                color: AppColors.ivory,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 2),
            DefaultTextStyle(
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(_fmt(v.position)), Text(_fmt(v.duration))],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Nút vàng chính "Xuất video HD" hai dòng + nút tròn tải xuống bên phải.
class _ExportHdButton extends StatelessWidget {
  const _ExportHdButton({required this.subtitle, required this.onPressed});

  final String subtitle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: 'Xuất video HD. $subtitle',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: accent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Xuất video HD',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onGold,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF4A2A10),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.onGold,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.download_rounded, size: 20, color: accent),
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
