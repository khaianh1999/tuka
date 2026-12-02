// ============================================================================
// Màn 12 – Video của tôi (tab "Video")
// ----------------------------------------------------------------------------
// Hiển thị danh sách video và thiệp đã xuất lưu cục bộ trên máy:
//   - Lưới 2 cột: ảnh bìa, thời lượng (hoặc "Thiệp"), nhãn HD, tiêu đề, ngày.
//   - Chạm thẻ -> xem lại toàn màn hình (phát video / phóng to thiệp).
//   - Menu 3 chấm -> Xem lại | Chia sẻ | Xoá.
//   - Thẻ "Sao lưu vào Drive" giữ nguyên trạng thái Sắp ra mắt (Mùa 2).
// ============================================================================

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';
import '../my_creations/data/creations_repository.dart';
import '../my_creations/domain/creation_item.dart';
import 'home_shell.dart';

enum _Filter { all, video, card }

class MyVideosTab extends ConsumerStatefulWidget {
  const MyVideosTab({super.key});

  @override
  ConsumerState<MyVideosTab> createState() => _MyVideosTabState();
}

class _MyVideosTabState extends ConsumerState<MyVideosTab> {
  _Filter _filter = _Filter.all;

  String _subtitle(List<CreationItem> items) {
    if (items.isEmpty) return 'Video và thiệp lưu trên máy này';
    final vCount = items.where((i) => i.type == CreationType.video).length;
    final cCount = items.where((i) => i.type == CreationType.card).length;
    final parts = <String>[
      if (vCount > 0) '$vCount video',
      if (cCount > 0) '$cCount thiệp',
      'lưu trên máy này',
    ];
    return parts.join(' · ');
  }

  Future<void> _share(CreationItem item) async {
    final f = File(item.filePath);
    if (!f.existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tìm thấy file trên máy.')),
        );
      }
      return;
    }
    await SharePlus.instance.share(
      ShareParams(files: [XFile(item.filePath)], text: 'Làm bằng TuKA'),
    );
  }

  Future<void> _confirmDelete(CreationItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Xoá khỏi danh sách?'),
        content: Text(
          'Xoá "${item.title}" khỏi mục Video của tôi. '
          'Bản đã lưu trong Thư viện ảnh của máy vẫn được giữ nguyên.',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Huỷ'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(myCreationsProvider.notifier).delete(item.id);
    }
  }

  void _openViewer(CreationItem item) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (_) => _CreationViewerDialog(
        item: item,
        onShare: () => _share(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(myCreationsProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final hasVideos = items.any((i) => i.type == CreationType.video);
    final hasCards = items.any((i) => i.type == CreationType.card);
    final effectiveFilter = (!hasVideos || !hasCards) ? _Filter.all : _filter;
    final shown = switch (effectiveFilter) {
      _Filter.all => items,
      _Filter.video => items.where((i) => i.type == CreationType.video).toList(),
      _Filter.card => items.where((i) => i.type == CreationType.card).toList(),
    };

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
        children: [
          Semantics(
            header: true,
            child: Text('Video của tôi', style: AppTheme.display(32)),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.smartphone_rounded, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _subtitle(items),
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.cloud_upload_outlined, size: 18, color: accent),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sao lưu vào Drive của bạn',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      SizedBox(height: 1),
                      Text('Đổi máy không mất video. Sắp ra mắt.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (hasVideos && hasCards) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                for (final entry in const [
                  (_Filter.all, 'Tất cả'),
                  (_Filter.video, 'Video'),
                  (_Filter.card, 'Thiệp'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.$2),
                      selected: effectiveFilter == entry.$1,
                      onSelected: (_) => setState(() => _filter = entry.$1),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          if (shown.isEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.ivory.withValues(alpha: 0.10)),
              ),
              child: Column(
                children: [
                  Icon(Icons.smart_display_outlined, size: 36, color: accent),
                  const SizedBox(height: 12),
                  const Text(
                    'Video và thiệp bạn làm xong sẽ hiện ngay tại đây và lưu trong Thư viện ảnh của máy.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Tạo ngay',
                    icon: Icons.movie_creation_outlined,
                    onPressed: () => ref.read(homeTabIndexProvider.notifier).state = 0,
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 18,
                childAspectRatio: 0.56,
              ),
              itemCount: shown.length,
              itemBuilder: (_, i) => _CreationTile(
                item: shown[i],
                accent: accent,
                onTap: () => _openViewer(shown[i]),
                onShare: () => _share(shown[i]),
                onDelete: () => _confirmDelete(shown[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _CreationTile extends StatelessWidget {
  const _CreationTile({
    required this.item,
    required this.accent,
    required this.onTap,
    required this.onShare,
    required this.onDelete,
  });

  final CreationItem item;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final thumbFile = item.thumbnailPath != null ? File(item.thumbnailPath!) : null;
    final hasThumb = thumbFile != null && thumbFile.existsSync();
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Mở ${item.title}',
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasThumb)
                      Image.file(thumbFile, fit: BoxFit.cover)
                    else
                      ColoredBox(
                        color: AppColors.surface,
                        child: Icon(
                          item.type == CreationType.video
                              ? Icons.play_circle_outline_rounded
                              : Icons.style_outlined,
                          size: 38,
                          color: accent.withValues(alpha: 0.5),
                        ),
                      ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66000000), Color(0x00000000)],
                          stops: [0, 0.35],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              item.type == CreationType.video ? item.durationLabel : 'Thiệp',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ivory,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          if (item.isHd) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Text(
                                'HD',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onGold,
                                ),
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
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.templateName} · ${item.relativeDateLabel(now)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              iconSize: 20,
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.textMuted),
              color: AppColors.surfaceHigh,
              onSelected: (v) {
                switch (v) {
                  case 'view':
                    onTap();
                  case 'share':
                    onShare();
                  case 'delete':
                    onDelete();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'view', child: Text('Xem lại')),
                PopupMenuItem(value: 'share', child: Text('Chia sẻ')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Xoá', style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _CreationViewerDialog extends StatefulWidget {
  const _CreationViewerDialog({required this.item, required this.onShare});

  final CreationItem item;
  final VoidCallback onShare;

  @override
  State<_CreationViewerDialog> createState() => _CreationViewerDialogState();
}

class _CreationViewerDialogState extends State<_CreationViewerDialog> {
  VideoPlayerController? _player;
  String? _error;
  double? _dragMs;
  bool _muted = false;

  static String _fmt(Duration d) {
    final s = d.inSeconds.clamp(0, 359999);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _seekBy(VideoPlayerController p, int deltaSeconds) async {
    final totalMs = p.value.duration.inMilliseconds;
    if (totalMs <= 0) return;
    final nextMs =
        (p.value.position.inMilliseconds + deltaSeconds * 1000).clamp(0, totalMs);
    await p.seekTo(Duration(milliseconds: nextMs));
  }

  Future<void> _toggleMute(VideoPlayerController p) async {
    final next = !_muted;
    setState(() => _muted = next);
    await p.setVolume(next ? 0 : 1);
  }

  @override
  void initState() {
    super.initState();
    if (widget.item.type == CreationType.video) {
      final p = VideoPlayerController.file(File(widget.item.filePath));
      _player = p;
      unawaited(p.initialize().then((_) async {
        if (mounted) setState(() {});
        await p.setLooping(true);
        await p.play();
      }).catchError((Object e) {
        if (mounted) setState(() => _error = 'Không phát được video này.');
      }));
    }
  }

  @override
  void dispose() {
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _player;
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.ivory),
                  ),
                  Expanded(
                    child: Text(
                      widget.item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ivory,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Chia sẻ',
                    onPressed: widget.onShare,
                    icon: const Icon(Icons.ios_share_rounded, color: AppColors.ivory),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: widget.item.type == CreationType.card
                    ? InteractiveViewer(
                        child: Image.file(File(widget.item.filePath), fit: BoxFit.contain),
                      )
                    : _error != null
                        ? Text(_error!, style: const TextStyle(color: AppColors.textMuted))
                        : p != null && p.value.isInitialized
                            ? ValueListenableBuilder<VideoPlayerValue>(
                                valueListenable: p,
                                builder: (_, v, __) => GestureDetector(
                                  onTap: () => v.isPlaying ? p.pause() : p.play(),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      AspectRatio(
                                        aspectRatio: v.aspectRatio,
                                        child: VideoPlayer(p),
                                      ),
                                      if (!v.isPlaying)
                                        Container(
                                          width: 64,
                                          height: 64,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.55),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.play_arrow_rounded,
                                              size: 36, color: AppColors.ivory),
                                        ),
                                    ],
                                  ),
                                ),
                              )
                            : const CircularProgressIndicator(),
              ),
            ),
            if (widget.item.type == CreationType.video &&
                p != null &&
                p.value.isInitialized)
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: p,
                builder: (_, v, __) {
                  final totalMs = v.duration.inMilliseconds;
                  final maxMs = totalMs > 0 ? totalMs.toDouble() : 1.0;
                  final posMs = (_dragMs ?? v.position.inMilliseconds.toDouble())
                      .clamp(0.0, maxMs);
                  final effectivePos = Duration(milliseconds: posMs.round());
                  final accent = Theme.of(context).colorScheme.primary;
                  return Container(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.92),
                      border: Border(
                        top: BorderSide(color: AppColors.ivory.withValues(alpha: 0.08)),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3.5,
                            thumbShape:
                                const RoundSliderThumbShape(enabledThumbRadius: 7),
                            overlayShape:
                                const RoundSliderOverlayShape(overlayRadius: 16),
                            activeTrackColor: accent,
                            inactiveTrackColor: AppColors.ivory.withValues(alpha: 0.22),
                            thumbColor: AppColors.ivory,
                          ),
                          child: Slider(
                            min: 0,
                            max: maxMs,
                            value: posMs,
                            onChanged: (val) => setState(() => _dragMs = val),
                            onChangeEnd: (val) async {
                              setState(() => _dragMs = null);
                              await p.seekTo(Duration(milliseconds: val.round()));
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _fmt(effectivePos),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                _fmt(v.duration),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              tooltip: _muted ? 'Bật tiếng' : 'Tắt tiếng',
                              onPressed: () => _toggleMute(p),
                              icon: Icon(
                                _muted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                color: AppColors.ivory,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Lùi 5 giây',
                              onPressed: () => _seekBy(p, -5),
                              icon: const Icon(
                                Icons.replay_5_rounded,
                                color: AppColors.ivory,
                                size: 28,
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: v.isPlaying ? 'Tạm dừng' : 'Phát',
                              child: Material(
                                color: accent,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => v.isPlaying ? p.pause() : p.play(),
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Icon(
                                      v.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: AppColors.onGold,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tua 5 giây',
                              onPressed: () => _seekBy(p, 5),
                              icon: const Icon(
                                Icons.forward_5_rounded,
                                color: AppColors.ivory,
                                size: 28,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Phát lại từ đầu',
                              onPressed: () async {
                                await p.seekTo(Duration.zero);
                                await p.play();
                              },
                              icon: const Icon(
                                Icons.restart_alt_rounded,
                                color: AppColors.ivory,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
