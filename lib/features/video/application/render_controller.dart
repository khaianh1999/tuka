// ============================================================================
// RenderController – điều phối toàn bộ việc dựng video (màn 10)
// ----------------------------------------------------------------------------
// Các bước (hiện đúng như danh sách trên màn "Đang dựng"):
//   1. prepare   : nạp font của mẫu, vẽ cảnh mở đầu
//   2. decorate  : đọc từng ảnh (đã thu nhỏ) và vẽ thành cảnh theo bố cục của
//                  mẫu (SceneComposer), vẽ cảnh kết thúc, lớp hạt, watermark
//   3. music     : tải nhạc có giấy phép (nếu chọn) về file tạm
//   4. encode    : chạy FFmpeg (tiến độ 0..1): chuyển động, chuyển cảnh, nhạc
// Mỗi mẫu khác nhau ở VideoStyle (bố cục ảnh, chuyển động, kiểu chuyển cảnh,
// màu, hiệu ứng hạt, font) – xem domain/video_style.dart.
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
import 'package:photo_manager/photo_manager.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../premium/data/purchase_service.dart';
import '../data/ffmpeg_command_builder.dart';
import '../data/scene_composer.dart';
import '../data/video_renderer.dart';
import '../domain/video_models.dart';
import '../domain/video_style.dart';
import 'scene_assets.dart';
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
      _cleanOldRenders(dir, keep: work);

      // 1. Font + cảnh mở đầu
      final style = template.style;
      final fonts = await resolveSceneFonts(ref, style);
      final composer = SceneComposer(style: style, titleFont: fonts.title, captionFont: fonts.caption);
      final occasion = await occasionOf(ref, template);
      final year = _mainYear(draft.photos);
      final artBytes = await ref.read(storageBytesProvider(template.previewImage).future);
      var art = artBytes == null ? null : await SceneComposer.decode(artBytes);
      final introPath = '${work.path}/scene_00.rgba';
      await SceneComposer.saveRaw(
        await composer.introScene(
          background: art,
          eyebrow: occasion?.eyebrow ?? '',
          title: VideoStyle.withYear(style.introTitle, year),
          subtitle: VideoStyle.withYear(style.introSubtitle, year),
        ),
        introPath,
      );
      state = state.copyWith(progress: 0.03);

      // 2. Từng ảnh -> một cảnh theo bố cục của mẫu (ảnh được thu nhỏ trước,
      //    FFmpeg không phải giải mã ảnh gốc 12-50MP nữa).
      state = state.copyWith(step: RenderStep.decorate);
      final photoPaths = <String>[];
      Uint8List? lastBytes;
      for (var i = 0; i < draft.photos.length; i++) {
        final asset = draft.photos[i];
        final bytes = await asset.thumbnailDataWithSize(
          const ThumbnailSize(1920, 1920),
          quality: 92,
        );
        if (bytes == null) {
          _log.w('Ảnh ${asset.id} không đọc được, bỏ qua');
          continue;
        }
        final photo = await SceneComposer.decode(bytes);
        final path = '${work.path}/scene_${(i + 1).toString().padLeft(2, '0')}.rgba';
        final scene = await composer.photoScene(
          photo,
          index: photoPaths.length,
          caption: _captionOf(asset),
        );
        photo.dispose();
        await SceneComposer.saveRaw(scene, path);
        photoPaths.add(path);
        lastBytes = bytes;
        state = state.copyWith(progress: 0.03 + 0.17 * (i + 1) / draft.photos.length);
      }
      if (photoPaths.length < 2) {
        throw const AppException(
          ErrorCodes.renderFailed,
          'Không đọc được đủ ảnh để dựng video. Bạn chọn lại ảnh nhé.',
        );
      }

      // 3. Cảnh kết thúc (nền mờ từ ảnh cuối), lớp hạt, watermark
      final last = lastBytes == null ? null : await SceneComposer.decode(lastBytes, maxSide: 720);
      final message = draft.message.trim();
      final outroPath = '${work.path}/scene_99.rgba';
      await SceneComposer.saveRaw(
        await composer.outroScene(
          background: last ?? art,
          message: message.isEmpty ? VideoStyle.withYear(style.outroFallback, year) : message,
          footer: occasion?.name ?? template.name,
        ),
        outroPath,
      );
      last?.dispose();
      art?.dispose();
      art = null;

      ParticleLayer? particles;
      if (style.particles != ParticleKind.none) {
        final path = '${work.path}/particles.png';
        await SceneComposer.savePng(
          await SceneComposer.particleStrip(
            style.particles,
            width: cfg.videoWidth,
            tileHeight: cfg.videoHeight,
            seed: template.id.hashCode,
          ),
          path,
        );
        final motion = particleMotion(style.particles);
        final k = cfg.videoWidth / 720;
        particles = ParticleLayer(
          path: path,
          rises: style.particles.rises,
          speed: motion.speed * k,
          sway: motion.sway * k,
          period: cfg.videoHeight,
        );
      }
      String? markPath;
      if (!hd) {
        markPath = '${work.path}/watermark.png';
        await SceneComposer.savePng(await SceneComposer.watermark(videoWidth: cfg.videoWidth), markPath);
      }

      // 4. Nhạc
      state = state.copyWith(step: RenderStep.music, progress: 0.22);
      final musicPath = switch (draft.music) {
        NoMusic() => null,
        LocalMusic(:final path) => path,
        LicensedMusic(:final track) => await _downloadMusic(track, '${work.path}/music.m4a'),
      };

      // 5. FFmpeg
      state = state.copyWith(step: RenderStep.encode, progress: 0.25);
      final timing = template.timingFor(photoPaths.length, maxSeconds: cfg.videoMaxSeconds);
      final seconds = timing.sceneSeconds;
      SceneInput scene(String path, int i, SceneMotion motion) => SceneInput(
            path: path,
            seconds: seconds[i],
            motion: motion,
            rawWidth: composer.width,
            rawHeight: composer.height,
          );
      final spec = SlideshowSpec(
        scenes: [
          scene(introPath, 0, SceneMotion.gentleIn),
          for (var i = 0; i < photoPaths.length; i++) scene(photoPaths[i], i + 1, photoMotion(style.motion, i)),
          scene(outroPath, seconds.length - 1, SceneMotion.gentleIn),
        ],
        transitions: style.transitions,
        transitionSeconds: timing.transitionSeconds,
        outputPath: '${work.path}/tuka_${template.id}.mp4',
        width: cfg.videoWidth,
        height: cfg.videoHeight,
        encoder: platformEncoder(),
        particles: particles,
        watermarkPath: markPath,
        musicPath: musicPath,
      );
      final renderer = ref.read(videoRendererProvider);
      final out = await renderer.render(
        spec,
        onProgress: (p) => state = state.copyWith(progress: 0.25 + 0.75 * p),
      );
      // Ảnh cảnh thô (~8MB/cảnh) không cần nữa.
      for (final f in work.listSync()) {
        if (f.path.endsWith('.rgba')) f.deleteSync();
      }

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

  /// Năm xuất hiện nhiều nhất trong ảnh ("Năm 2026" ở cảnh mở đầu).
  static int _mainYear(List<AssetEntity> photos) {
    final count = <int, int>{};
    for (final p in photos) {
      final y = p.createDateTime.year;
      if (y > 1990) count[y] = (count[y] ?? 0) + 1;
    }
    if (count.isEmpty) return DateTime.now().year;
    return count.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  static String? _captionOf(AssetEntity a) {
    final d = a.createDateTime;
    return d.year > 1990 ? photoCaption(d) : null;
  }

  /// Xóa thư mục dựng cũ (video đã lưu vào "Video của tôi" là bản copy).
  void _cleanOldRenders(Directory tmp, {required Directory keep}) {
    try {
      for (final e in tmp.listSync()) {
        if (e is Directory && e.path != keep.path && e.path.split(Platform.pathSeparator).last.startsWith('render_')) {
          e.deleteSync(recursive: true);
        }
      }
    } catch (e, s) {
      _log.w('Không dọn được thư mục dựng cũ', e, s);
    }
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
