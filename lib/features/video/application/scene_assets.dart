// ============================================================================
// SceneAssets – font, ảnh mẫu và bản xem trước các cảnh của một mẫu video
// ----------------------------------------------------------------------------
// Dùng chung cho RenderController (dựng video thật) và màn Chi tiết mẫu
// (dải "Các cảnh trong mẫu" vẽ bằng chính SceneComposer, nên xem trước giống
// hệt video sẽ dựng).
// ============================================================================

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../greeting_card/data/font_service.dart';
import '../../greeting_card/data/greeting_repository.dart';
import '../../greeting_card/domain/greeting_models.dart';
import '../../occasions/occasion.dart';
import '../data/scene_composer.dart';
import '../domain/video_models.dart';
import '../domain/video_style.dart';

final _log = AppLogger.tag('SceneAssets');

/// Font đóng gói sẵn trong app (luôn dùng được).
const _bundledFonts = {'BeVietnamPro', 'NotoSerifDisplay'};

/// Nạp font tiêu đề + chú thích của [style]. Font nào không nạp được thì
/// dùng font đóng gói (không bao giờ chặn việc dựng video).
Future<({String title, String caption})> resolveSceneFonts(Ref ref, VideoStyle style) async {
  final svc = ref.read(fontServiceProvider);
  List<FontAsset> fonts;
  try {
    fonts = await ref.read(cardFontsProvider.future);
  } catch (e, s) {
    _log.w('Không đọc được danh sách font, dùng font đóng gói', e, s);
    fonts = const [];
  }
  Future<String> load(String family, String fallback) async {
    if (_bundledFonts.contains(family)) return family;
    for (final f in fonts) {
      if (f.family == family) {
        try {
          await svc.ensureLoaded(f);
        } catch (e, s) {
          _log.w('Không nạp được font "$family"', e, s);
        }
        return svc.isLoaded(family) ? family : fallback;
      }
    }
    _log.w('Không có font "$family" trong danh sách, dùng $fallback');
    return fallback;
  }

  final results = await Future.wait([
    load(style.titleFont, 'NotoSerifDisplay'),
    load(style.captionFont, 'BeVietnamPro'),
  ]);
  return (title: results[0], caption: results[1]);
}

/// Ảnh trong Firebase Storage (vd ảnh xem trước của mẫu) dạng byte. Null nếu lỗi.
final storageBytesProvider = FutureProvider.family<Uint8List?, String>(
  (ref, path) async {
    if (path.isEmpty) return null;
    try {
      return await FirebaseStorage.instance.ref(path).getData(8 * 1024 * 1024);
    } catch (e, s) {
      _log.w('Không tải được "$path"', e, s);
      return null;
    }
  },
  name: 'storageBytesProvider',
);

/// Dịp lễ của mẫu (để lấy dòng chữ nhỏ "TẾT ĐINH MÙI · 2027" cho cảnh mở đầu).
Future<Occasion?> occasionOf(Ref ref, VideoTemplate t) async {
  final id = t.meta.occasion;
  if (id == null) return null;
  try {
    final all = await ref.read(occasionsProvider.future);
    return all.where((o) => o.meta.id == id).firstOrNull;
  } catch (_) {
    return null;
  }
}

/// Ảnh PNG nhỏ (360x640) của các cảnh: mở đầu, 2 cảnh ảnh, kết thúc.
/// Ảnh xem trước của mẫu đóng vai "ảnh của bạn".
final templateScenePreviewsProvider = FutureProvider.autoDispose.family<List<Uint8List>, VideoTemplate>(
  (ref, t) async {
    final style = t.style;
    final fonts = await resolveSceneFonts(ref, style);
    final art = await ref.watch(storageBytesProvider(t.previewImage).future);
    final occasion = await occasionOf(ref, t);
    final composer = SceneComposer(
      style: style,
      width: 360,
      height: 640,
      titleFont: fonts.title,
      captionFont: fonts.caption,
    );
    final photo = art == null ? null : await SceneComposer.decode(art, maxSide: 900);
    final strip = style.particles == ParticleKind.none
        ? null
        : await SceneComposer.particleStrip(style.particles, width: 360, tileHeight: 640, seed: 7);
    final year = DateTime.now().year;
    final now = DateTime.now();
    final out = <Uint8List>[];
    Future<void> add(Future<ui.Image> scene, double shift) async {
      var img = await scene;
      if (strip != null) img = await _withParticles(img, strip, shift);
      out.add(await SceneComposer.pngBytes(img));
    }

    await add(
      composer.introScene(
        background: photo,
        eyebrow: occasion?.eyebrow ?? '',
        title: VideoStyle.withYear(style.introTitle, year),
        subtitle: VideoStyle.withYear(style.introSubtitle, year),
      ),
      0.1,
    );
    if (photo != null) {
      await add(composer.photoScene(photo, index: 0, caption: photoCaption(now)), 0.35);
      await add(composer.photoScene(photo, index: 1, caption: photoCaption(now)), 0.6);
    }
    await add(
      composer.outroScene(
        background: photo,
        message: VideoStyle.withYear(style.outroFallback, year),
        footer: occasion?.name ?? t.name,
      ),
      0.85,
    );
    photo?.dispose();
    strip?.dispose();
    return out;
  },
  name: 'templateScenePreviewsProvider',
);

/// Chú thích dưới ảnh: "Tháng 2 · 2026".
String photoCaption(DateTime d) => 'Tháng ${d.month} · ${d.year}';

/// Vẽ lớp hạt lên một cảnh (chỉ dùng cho bản xem trước; video thật để FFmpeg làm).
Future<ui.Image> _withParticles(ui.Image base, ui.Image strip, double shift) async {
  final recorder = ui.PictureRecorder();
  final c = Canvas(recorder);
  c.drawImage(base, Offset.zero, Paint());
  final dy = -strip.height / 2 * shift;
  c.drawImage(strip, Offset(0, dy), Paint()..filterQuality = FilterQuality.medium);
  final img = await recorder.endRecording().toImage(base.width, base.height);
  base.dispose();
  return img;
}
