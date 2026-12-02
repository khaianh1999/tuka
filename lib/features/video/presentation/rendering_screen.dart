// ============================================================================
// Màn 10 – Đang dựng video
// ----------------------------------------------------------------------------
// Tự chạy RenderController.start() khi mở màn. Xong -> thay bằng màn Xem
// trước. Lỗi -> hiện thông báo + nút thử lại. Không có quảng cáo ở màn này.
// Giữ màn hình sáng là việc của nền tảng (có thể thêm wakelock_plus nếu cần).
// ============================================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart' show ThumbnailSize;
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../../remote_config/domain/remote_app_config.dart';
import '../application/render_controller.dart';
import '../application/video_draft.dart';
import '../domain/video_models.dart';

class RenderingScreen extends ConsumerStatefulWidget {
  const RenderingScreen({super.key});

  @override
  ConsumerState<RenderingScreen> createState() => _RenderingScreenState();
}

class _RenderingScreenState extends ConsumerState<RenderingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    unawaited(_setWakelock(false));
    super.dispose();
  }

  Future<void> _setWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  Future<void> _run() async {
    // Công tắc từ xa: tắt xuất video khi phát hiện lỗi hàng loạt.
    if (!ref.read(featureOnProvider(FeatureKeys.videoExport))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tính năng dựng video đang bảo trì, bạn thử lại sau nhé.')),
      );
      context.pop();
      return;
    }
    await _setWakelock(true);
    try {
      final file = await ref.read(renderControllerProvider.notifier).start();
      if (file != null && mounted) context.pushReplacement(Routes.preview);
    } finally {
      await _setWakelock(false);
    }
  }

  /// Nhãn từng bước, lấy số ảnh và tên nhạc từ bản nháp.
  static Map<RenderStep, String> _labels(VideoDraft draft) => {
        RenderStep.prepare: draft.photos.isEmpty
            ? 'Sắp xếp ảnh theo thời gian'
            : 'Sắp xếp ${draft.photos.length} ảnh theo thời gian',
        RenderStep.decorate: 'Thêm khung và chuyển cảnh',
        RenderStep.music: switch (draft.music) {
          LicensedMusic(:final track) => 'Ghép nhạc ${track.name}',
          LocalMusic() => 'Ghép nhạc trong máy',
          NoMusic() => 'Ghép nhạc nền',
        },
        RenderStep.encode: 'Xuất bản xem trước',
      };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(renderControllerProvider);
    final draft = ref.watch(videoDraftProvider);
    final percent = (s.progress * 100).round();
    final labels = _labels(draft).entries.toList();

    return PopScope(
      canPop: !s.running,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 48, 24, 30),
                  child: Column(
                    children: [
                      _ProgressRing(
                        progress: s.progress,
                        percent: percent,
                        cover: draft.photos.isEmpty
                            ? null
                            : AssetEntityImage(
                                draft.photos.first,
                                isOriginal: false,
                                thumbnailSize: const ThumbnailSize.square(420),
                                fit: BoxFit.cover,
                              ),
                      ),
                      const SizedBox(height: 36),
                      Text(
                        s.error == null ? 'Đang dựng video' : 'Chưa dựng được',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(30),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.error?.userMessage ?? 'Giữ app mở trong lúc dựng nhé.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 30),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < labels.length; i++)
                              _StepRow(
                                label: labels[i].value,
                                status: s.step.index > labels[i].key.index
                                    ? _StepStatus.done
                                    : (s.step == labels[i].key
                                        ? _StepStatus.current
                                        : _StepStatus.pending),
                                showDivider: i < labels.length - 1,
                              ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.textMuted),
                          SizedBox(width: 6),
                          Text(
                            'Xử lý trên máy, không cần mạng',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (s.error != null) ...[
                        PrimaryButton(label: 'Thử lại', onPressed: _run),
                        const SizedBox(height: 8),
                      ],
                      TextButton(
                        onPressed: () async {
                          if (s.running) {
                            await ref.read(renderControllerProvider.notifier).cancel();
                          }
                          if (context.mounted) context.pop();
                        },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          foregroundColor: AppColors.textMuted,
                          textStyle:
                              const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        child: const Text('Hủy'),
                      ),
                    ],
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

/// Vòng tiến độ 260: quầng sáng, ảnh tròn mờ ở giữa, cung màu nhấn + chấm đầu cung.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.progress, required this.percent, this.cover});

  final double progress;
  final int percent;
  final Widget? cover;

  static const _size = 260.0;
  static const _inner = 204.0;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Đã xong $percent phần trăm',
      excludeSemantics: true,
      child: SizedBox(
        width: _size,
        height: _size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Quầng sáng tỏa ra ngoài 30px.
            Positioned(
              left: -30,
              top: -30,
              right: -30,
              bottom: -30,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [accent.withValues(alpha: 0.18), accent.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
            SizedBox(
              width: _inner,
              height: _inner,
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    cover ?? const ColoredBox(color: AppColors.surface),
                    ColoredBox(color: AppColors.lacquer.withValues(alpha: 0.55)),
                  ],
                ),
              ),
            ),
            SizedBox.expand(
              child: CustomPaint(
                painter: _RingPainter(
                  progress: progress.clamp(0.0, 1.0),
                  color: accent,
                  track: AppColors.ivory.withValues(alpha: 0.12),
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$percent%',
                  style: AppTheme.display(56).copyWith(
                    letterSpacing: -0.03 * 56,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.track});

  final double progress;
  final Color color;
  final Color track;

  static const _radius = 118.0;
  static const _stroke = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: _radius);
    canvas.drawCircle(
      c,
      _radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = track,
    );
    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    final end = -math.pi / 2 + sweep;
    canvas.drawCircle(
      c + Offset(math.cos(end), math.sin(end)) * _radius,
      7,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

enum _StepStatus { done, current, pending }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.status, required this.showDivider});

  final String label;
  final _StepStatus status;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final Widget mark = switch (status) {
      _StepStatus.done => Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check_rounded, size: 15, color: accent),
        ),
      _StepStatus.current => Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: accent, width: 2),
          ),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
        ),
      _StepStatus.pending => Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ivory.withValues(alpha: 0.3), width: 1.5),
          ),
        ),
    };
    final style = switch (status) {
      _StepStatus.done => const TextStyle(fontSize: 14, color: AppColors.textMuted),
      _StepStatus.current => const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ivory,
        ),
      _StepStatus.pending => const TextStyle(fontSize: 14, color: AppColors.textDisabled),
    };
    final stateLabel = switch (status) {
      _StepStatus.done => 'đã xong',
      _StepStatus.current => 'đang làm',
      _StepStatus.pending => 'chưa làm',
    };
    return Semantics(
      label: '$label, $stateLabel',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: showDivider
            ? BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.ivory.withValues(alpha: 0.06)),
                ),
              )
            : null,
        child: Row(
          children: [
            mark,
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: style)),
          ],
        ),
      ),
    );
  }
}
