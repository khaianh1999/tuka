// ============================================================================
// Màn 9 – Chữ và nhạc
// ----------------------------------------------------------------------------
// - Lời nhắn cảnh cuối: gõ tự do hoặc chạm câu gợi ý (lấy từ mẫu).
//   Ô xem trước nhỏ (ảnh cuối + lời nhắn) cập nhật theo lúc gõ.
// - Nhạc nền: nhạc có giấy phép (Firestore musicTracks, chạm nút phát để nghe
//   thử) | không nhạc | chọn nhạc có sẵn trong máy (file_picker).
// - Nút "Dựng video" -> màn Đang dựng.
// ============================================================================

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart' show ThumbnailSize;
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/widgets/storage_image.dart';
import '../application/video_catalog.dart';
import '../application/video_draft.dart';
import '../domain/video_models.dart';

class ComposeScreen extends ConsumerStatefulWidget {
  const ComposeScreen({super.key});

  @override
  ConsumerState<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends ConsumerState<ComposeScreen> {
  static final _log = AppLogger.tag('Compose');
  late final TextEditingController _msg =
      TextEditingController(text: ref.read(videoDraftProvider).message);
  VideoPlayerController? _audioPlayer;
  VoidCallback? _audioListener;
  String? _playingId;
  String? _loadingId;

  @override
  void dispose() {
    _disposeAudio();
    _msg.dispose();
    super.dispose();
  }

  void _disposeAudio() {
    final p = _audioPlayer;
    if (p != null && _audioListener != null) {
      p.removeListener(_audioListener!);
    }
    _audioListener = null;
    _audioPlayer = null;
    unawaited(p?.dispose());
  }

  Future<void> _stopPreview() async {
    _disposeAudio();
    if (mounted) {
      setState(() {
        _playingId = null;
        _loadingId = null;
      });
    }
  }

  Future<void> _togglePreview({
    required String id,
    String? storagePath,
    String? localPath,
  }) async {
    if (_playingId == id || _loadingId == id) {
      await _stopPreview();
      return;
    }
    _disposeAudio();
    setState(() {
      _playingId = null;
      _loadingId = id;
    });
    try {
      final VideoPlayerController player;
      if (localPath != null) {
        player = VideoPlayerController.file(File(localPath));
      } else if (storagePath != null) {
        final url = await FirebaseStorage.instance.ref(storagePath).getDownloadURL();
        player = VideoPlayerController.networkUrl(Uri.parse(url));
      } else {
        throw StateError('Missing audio source');
      }
      _audioPlayer = player;
      await player.initialize();
      if (!mounted || _audioPlayer != player) {
        await player.dispose();
        return;
      }
      await player.setLooping(false);
      void onTick() {
        final v = player.value;
        if (v.isInitialized &&
            v.duration > Duration.zero &&
            v.position >= v.duration &&
            !v.isPlaying &&
            mounted &&
            _playingId == id) {
          setState(() => _playingId = null);
        }
      }

      _audioListener = onTick;
      player.addListener(onTick);
      await player.play();
      if (mounted) {
        setState(() {
          _loadingId = null;
          _playingId = id;
        });
      }
    } catch (e, s) {
      _log.w('Không phát được nhạc nghe thử ($id)', e, s);
      _disposeAudio();
      if (mounted) {
        setState(() {
          _loadingId = null;
          _playingId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chưa có file nhạc nghe thử cho bài này.')),
        );
      }
    }
  }

  Future<void> _pickLocalMusic(VideoDraftController ctrl) async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.audio);
      final path = files.firstOrNull?.path;
      if (path == null || path.isEmpty) return;
      ctrl.setMusic(LocalMusic(path));
      _log.i('Chọn nhạc từ máy: $path');
    } catch (e, s) {
      _log.e('Chọn nhạc trong máy lỗi', e, s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không mở được trình chọn nhạc trên máy.')),
        );
      }
    }
  }

  static String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;

  static String _mmss(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(videoDraftProvider);
    final ctrl = ref.read(videoDraftProvider.notifier);
    final tracks = ref.watch(musicTracksProvider).valueOrNull ?? const [];
    if (!draft.musicTouched && tracks.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(videoDraftProvider.notifier).applyDefaultMusic(tracks);
      });
    }
    final accent = Theme.of(context).colorScheme.primary;
    final suggestions = draft.template?.suggestedMessages ?? const <String>[];

    String? selectedId() => switch (draft.music) {
          LicensedMusic(:final track) => track.id,
          NoMusic() => 'none',
          LocalMusic() => 'local',
        };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _StepHeader(step: 3, total: 3),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                children: [
                  // Ô xem trước cảnh cuối + tiêu đề.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _EndScenePreview(draft: draft),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Thêm lời nhắn', style: AppTheme.display(30)),
                              const SizedBox(height: 6),
                              const Text(
                                'Hiện ở cảnh cuối. Không muốn thì bỏ trống cũng được.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _SectionLabel('Câu cuối video'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _msg,
                    maxLength: 60,
                    onChanged: ctrl.setMessage,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.ivory,
                    ),
                    decoration: InputDecoration(
                      // Thiết kế không có bộ đếm ký tự; vẫn giới hạn 60 ký tự.
                      semanticCounterText: '',
                      counterText: '',
                      hintText: 'Viết một câu cho năm của bạn',
                      hintStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDisabled,
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      border: _inputBorder(accent),
                      enabledBorder: _inputBorder(accent),
                      focusedBorder: _inputBorder(accent, focused: true),
                    ),
                  ),
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final s in suggestions)
                          _SuggestionChip(
                            label: s,
                            selected: draft.message == s,
                            onTap: () {
                              _msg.text = s;
                              ctrl.setMessage(s);
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  const _SectionLabel('Nhạc nền'),
                  const SizedBox(height: 10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                        children: [
                          for (final t in tracks)
                            _MusicRow(
                              icon: _playingId == t.id
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              loading: _loadingId == t.id,
                              title: t.name,
                              subtitle: [
                                if (t.artist.isNotEmpty) t.artist,
                                if (t.seconds > 0) _mmss(t.seconds),
                              ].join(' · '),
                              selected: selectedId() == t.id,
                              showDivider: true,
                              onTap: () => ctrl.setMusic(LicensedMusic(t)),
                              onIconTap: () => _togglePreview(id: t.id, storagePath: t.file),
                            ),
                          _MusicRow(
                            icon: Icons.music_off_rounded,
                            title: 'Không dùng nhạc',
                            subtitle: 'Tự thêm khi đăng TikTok, Facebook',
                            selected: selectedId() == 'none',
                            showDivider: true,
                            onTap: () {
                              unawaited(_stopPreview());
                              ctrl.setMusic(const NoMusic());
                            },
                          ),
                          if (draft.music case LocalMusic(:final path))
                            _MusicRow(
                              icon: _playingId == 'local'
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              loading: _loadingId == 'local',
                              title: _fileName(path),
                              subtitle: 'Nhạc từ máy · chạm lại để đổi bài',
                              selected: true,
                              showDivider: false,
                              onTap: () => _pickLocalMusic(ctrl),
                              onIconTap: () => _togglePreview(id: 'local', localPath: path),
                            )
                          else
                            _PickLocalMusicRow(onTap: () => _pickLocalMusic(ctrl)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: _ArrowCta(
                label: 'Dựng video',
                icon: Icons.auto_awesome_rounded,
                onPressed: () {
                  unawaited(_stopPreview());
                  context.push(Routes.rendering);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color accent, {bool focused = false}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: focused ? accent : accent.withValues(alpha: 0.45),
          width: focused ? 1.5 : 1,
        ),
      );
}

/// Hàng trên cùng: nút quay lại + thanh 3 bước + "3/3".
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            tooltip: 'Quay lại',
            icon: const Icon(Icons.chevron_left_rounded, size: 28, color: AppColors.ivory),
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
            padding: EdgeInsets.zero,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              label: 'Bước $step trên $total',
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: i < step
                              ? accent
                              : AppColors.ivory.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          ExcludeSemantics(
            child: Text(
              '$step/$total',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung dọc nhỏ 80x142: ảnh cuối của video + lời nhắn ở đáy (giống cảnh cuối).
class _EndScenePreview extends StatelessWidget {
  const _EndScenePreview({required this.draft});

  final VideoDraft draft;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final Widget image;
    if (draft.photos.isNotEmpty) {
      image = AssetEntityImage(
        draft.photos.last,
        isOriginal: false,
        thumbnailSize: const ThumbnailSize(160, 284),
        fit: BoxFit.cover,
      );
    } else if (draft.template != null) {
      image = StorageImage(draft.template!.previewImage);
    } else {
      image = const ColoredBox(color: AppColors.surface);
    }
    return ExcludeSemantics(
      child: Container(
        width: 80,
        height: 142,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xD90A0403)],
                    stops: [0.5, 1],
                  ),
                ),
              ),
              Positioned(
                left: 7,
                right: 7,
                bottom: 8,
                child: Text(
                  draft.message,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(11).copyWith(height: 1.2, letterSpacing: 0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ivory,
          ),
        ),
      );
}

/// Chip câu gợi ý: nhìn cao 36 nhưng vùng chạm 44 (đệm trong suốt trên/dưới).
class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.18)
                  : AppColors.ivory.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.ivory.withValues(alpha: 0.14)),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.ivory,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Một dòng nhạc: biểu tượng tròn, tên + mô tả, nút radio tự vẽ.
class _MusicRow extends StatelessWidget {
  const _MusicRow({
    required this.icon,
    this.loading = false,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.showDivider,
    required this.onTap,
    this.onIconTap,
  });

  final IconData icon;
  final bool loading;
  final String title;
  final String subtitle;
  final bool selected;
  final bool showDivider;
  final VoidCallback onTap;
  final VoidCallback? onIconTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final iconWidget = Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: loading
          ? SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: accent),
            )
          : Icon(icon, size: 17, color: accent),
    );
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: subtitle.isEmpty ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: Material(
        color: selected ? accent.withValues(alpha: 0.08) : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: showDivider
                ? BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.ivory.withValues(alpha: 0.06)),
                    ),
                  )
                : null,
            child: Row(
              children: [
                if (onIconTap != null)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onIconTap,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: iconWidget,
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: iconWidget,
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ivory,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.onGold : Colors.transparent,
                    border: selected
                        ? Border.all(color: accent, width: 6)
                        : Border.all(
                            color: AppColors.ivory.withValues(alpha: 0.35),
                            width: 1.5,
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

/// Dòng "+ Chọn nhạc có sẵn trong máy" ở đáy khối Nhạc nền.
class _PickLocalMusicRow extends StatelessWidget {
  const _PickLocalMusicRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: 'Chọn nhạc có sẵn trong máy',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withValues(alpha: 0.55)),
                  ),
                  child: Icon(Icons.add_rounded, size: 18, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Chọn nhạc có sẵn trong máy',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: accent,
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

/// Nút chính kiểu thiết kế: chữ bên trái, vòng tròn tối chứa biểu tượng bên phải.
class _ArrowCta extends StatelessWidget {
  const _ArrowCta({required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: enabled ? accent : accent.withValues(alpha: 0.5),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onGold,
                        ),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.onGold,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 18, color: accent),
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
