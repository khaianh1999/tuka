// ============================================================================
// RenderController – điều phối toàn bộ việc dựng video (màn 10)
// ----------------------------------------------------------------------------
// Các bước (hiện đúng như danh sách trên màn "Đang dựng"):
//   1. prepare   : xuất ảnh gốc ra file tạm theo đúng thứ tự
//   2. decorate  : tải khung trang trí + vẽ lời nhắn thành PNG
//   3. music     : tải nhạc có giấy phép (nếu chọn) về file tạm
//   4. encode    : chạy FFmpeg (tiến độ 0..1)
// Bản miễn phí có watermark "TuKA" ở góc. Mở khóa HD (VIP hoặc xem quảng
// cáo ở màn Xem trước) thì gọi start() lần nữa để dựng lại bản sạch.
// Công tắc từ xa: config/app.features.videoExport = false -> không cho dựng.
// ============================================================================

import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/text_overlay_painter.dart';
import '../../premium/data/purchase_service.dart';
import '../data/ffmpeg_command_builder.dart';
import '../data/video_renderer.dart';
import '../domain/video_models.dart';
import 'video_draft.dart';

enum RenderStep { prepare, decorate, music, encode, done }

@immutable
class RenderState {
  const RenderState({
    this.step = RenderStep.prepare,
    this.progress = 0,
    this.running = false,
    this.error,
  });

  final RenderStep step;

  /// 0..1 cho thanh tiến độ tổng.
  final double progress;
  final bool running;
  final AppException? error;

  RenderState copyWith({
    RenderStep? step,
    double? progress,
    bool? running,
    AppException? error,
  }) =>
      RenderState(
        step: step ?? this.step,
        progress: progress ?? this.progress,
        running: running ?? this.running,
        error: error,
      );
}

class RenderController extends Notifier<RenderState> {
  final _log = AppLogger.tag('Render');

  @override
  RenderState build() => const RenderState();

  Future<File?> start() async {
    final draft = ref.read(videoDraftProvider);
    final template = draft.template;
    if (template == null || draft.photos.length < 2) {
      _log.e('Thiếu mẫu hoặc ảnh: $draft');
      return null;
    }
    _log.i('Bắt đầu dựng: $draft');
    state = const RenderState(running: true);
    final cfg = AppConfig.instance;
    final sw = Stopwatch()..start();
    final hd = draft.unlockedHd || ref.read(isVipProvider);
    unawaited(AppAnalytics.renderStart(
      templateId: template.id,
      photoCount: draft.photos.length,
      hasMusic: draft.music is! NoMusic,
      isHd: hd,
    ));

    try {
      final dir = await getTemporaryDirectory();
      final work = Directory('${dir.path}/render_${DateTime.now().millisecondsSinceEpoch}')
        ..createSync(recursive: true);

      // 1. Ảnh -> file tạm
      final photoPaths = <String>[];
      for (var i = 0; i < draft.photos.length; i++) {
        final f = await draft.photos[i].originFile ?? await draft.photos[i].file;
        if (f == null) {
          _log.w('Ảnh ${draft.photos[i].id} không đọc được, bỏ qua');
          continue;
        }
        photoPaths.add(f.path);
        state = state.copyWith(progress: 0.15 * (i + 1) / draft.photos.length);
      }

      // 2. Khung + lời nhắn
      state = state.copyWith(step: RenderStep.decorate);
      String? framePath;
      final hd = draft.unlockedHd || ref.read(isVipProvider);
      if (template.frameImage != null) {
        framePath = await _download(template.frameImage!, '${work.path}/frame.png');
      }
      String? textPath;
      final message = draft.message.trim();
      if (message.isNotEmpty) {
        textPath = (await TextOverlayPainter.renderToPng(
          text: message,
          width: cfg.videoWidth,
          height: cfg.videoHeight,
          outputPath: '${work.path}/text.png',
        ))
            .path;
      }
      String? markPath;
      if (!hd) {
        markPath = (await TextOverlayPainter.renderWatermarkPng(
          width: cfg.videoWidth,
          height: cfg.videoHeight,
          outputPath: '${work.path}/watermark.png',
        ))
            .path;
      }

      // 3. Nhạc
      state = state.copyWith(step: RenderStep.music, progress: 0.2);
      final musicPath = switch (draft.music) {
        NoMusic() => null,
        LocalMusic(:final path) => path,
        LicensedMusic(:final track) => await _downloadMusic(track, '${work.path}/music.m4a'),
      };

      // 4. FFmpeg
      state = state.copyWith(step: RenderStep.encode, progress: 0.25);
      final spec = SlideshowSpec(
        photoPaths: photoPaths,
        outputPath: '${work.path}/tuka_${template.id}.mp4',
        width: cfg.videoWidth,
        height: cfg.videoHeight,
        secondsPerPhoto: template.secondsPerPhoto,
        transitionSeconds: template.transitionSeconds,
        transition: template.transition,
        encoder: platformEncoder(),
        frameOverlayPath: framePath,
        textOverlayPath: textPath,
        watermarkOverlayPath: markPath,
        musicPath: musicPath,
      );
      final renderer = ref.read(videoRendererProvider);
      final out = await renderer.render(
        spec,
        onProgress: (p) => state = state.copyWith(progress: 0.25 + 0.75 * p),
      );

      ref.read(videoDraftProvider.notifier).setOutput(out);
      state = state.copyWith(step: RenderStep.done, progress: 1, running: false);
      final sizeBytes = out.lengthSync();
      _log.i('Xong trong ${sw.elapsed.inSeconds}s: ${out.path} '
          '(${(sizeBytes / 1e6).toStringAsFixed(1)} MB)');
      unawaited(AppAnalytics.renderSuccess(
        templateId: template.id,
        durationMs: sw.elapsedMilliseconds,
        encoder: renderer.lastUsedEncoder ?? spec.encoder,
        sizeKb: (sizeBytes / 1024).round(),
        isHd: hd,
      ));
      return out;
    } on AppException catch (e) {
      _log.e('Dựng thất bại: ${e.code}', e.cause, e.stack);
      unawaited(AppAnalytics.renderFailed(templateId: template.id, errorCode: e.code));
      state = state.copyWith(running: false, error: e);
    } catch (e, s) {
      _log.e('Dựng thất bại (lỗi không lường trước)', e, s);
      unawaited(AppAnalytics.renderFailed(
        templateId: template.id,
        errorCode: ErrorCodes.renderFailed,
      ));
      state = state.copyWith(
        running: false,
        error: AppException(
          ErrorCodes.renderFailed,
          'Có lỗi khi dựng video. Bạn thử lại nhé.',
          cause: e,
          stack: s,
        ),
      );
    }
    return null;
  }

  Future<void> cancel() async {
    await ref.read(videoRendererProvider).cancel();
    state = state.copyWith(running: false);
  }

  Future<String> _downloadMusic(MusicTrack track, String localPath) async {
    try {
      return await _download(track.file, localPath);
    } on FirebaseException catch (e, s) {
      throw AppException(
        ErrorCodes.renderFailed,
        'Không tải được bản nhạc nền "${track.name}". Bạn chọn bài khác hoặc "Không dùng nhạc" nhé.',
        cause: e,
        stack: s,
      );
    }
  }

  Future<String> _download(String storagePath, String localPath) async {
    final file = File(localPath);
    await FirebaseStorage.instance.ref(storagePath).writeToFile(file);
    _log.d('Tải $storagePath -> $localPath');
    return localPath;
  }
}

final renderControllerProvider = NotifierProvider<RenderController, RenderState>(
  RenderController.new,
  name: 'renderControllerProvider',
);
