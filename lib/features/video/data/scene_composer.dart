// ============================================================================
// SceneComposer – vẽ từng cảnh của video bằng Flutter (Canvas)
// ----------------------------------------------------------------------------
// Mỗi cảnh là MỘT khung hình tĩnh 1080x1920 (gấp 1.5 lần video 720x1280 để
// FFmpeg phóng/lia mà vẫn nét). FFmpeg chỉ lo chuyển động (zoompan), chuyển
// cảnh (xfade), lớp hạt và nhạc. Lợi ích:
//   - Ảnh gốc 12-50MP được thu nhỏ trước, FFmpeg không phải giải mã ảnh gốc
//     -> hết tốn RAM (trước đây ~760MB, máy 2GB bị treo).
//   - Bố cục, khung, chú thích, chữ tiếng Việt đều do Flutter vẽ: chuẩn dấu,
//     dùng đúng font thư pháp, dễ thêm kiểu mới.
//
// Toạ độ tính theo đơn vị u = width/1080 nên vẽ được ở mọi kích thước (màn Chi
// tiết mẫu dùng bản nhỏ 270x480 để xem trước các cảnh).
// ============================================================================

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../domain/video_style.dart';
import 'decorations.dart';

class SceneComposer {
  SceneComposer({
    required this.style,
    this.width = 1080,
    this.height = 1920,
    this.titleFont,
    this.captionFont,
  });

  final VideoStyle style;
  final int width;
  final int height;

  /// Font đã nạp được (null -> dùng font của style; nạp lỗi thì truyền font dự phòng).
  final String? titleFont;
  final String? captionFont;

  double get u => width / 1080;
  Rect get _full => Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  String get _title => titleFont ?? style.titleFont;
  String get _caption => captionFont ?? style.captionFont;

  static const _ivory = Color(0xFFF7EDE2);
  static const _ink = Color(0xFF3A2A20);

  // ---------------------------------------------------------------------------
  // Ảnh
  // ---------------------------------------------------------------------------

  /// Một cảnh ảnh theo bố cục của style. [index] để xoay polaroid / đổi chiều.
  Future<ui.Image> photoScene(ui.Image photo, {required int index, String? caption}) {
    return _record((c) {
      final cap = style.captions ? caption : null;
      switch (style.layout) {
        case PhotoLayout.fullBleed:
          _fullBleed(c, photo, cap);
        case PhotoLayout.blurFit:
          _blurFit(c, photo, cap);
        case PhotoLayout.polaroid:
          _polaroid(c, photo, index, cap);
        case PhotoLayout.framed:
          _framed(c, photo, cap);
      }
    });
  }

  void _fullBleed(Canvas c, ui.Image photo, String? cap) {
    _cover(c, photo, _full, _photoPaint());
    _vignette(c, 0.42);
    if (cap == null) return;
    // Chú thích góc trên trái (góc dưới hay bị nút TikTok/Facebook che).
    c.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), 420 * u),
      Paint()
        ..shader =
            ui.Gradient.linear(Offset.zero, Offset(0, 420 * u), [const Color(0x8C000000), const Color(0x00000000)]),
    );
    c.drawRect(Rect.fromLTWH(84 * u, 190 * u, 70 * u, 5 * u), Paint()..color = style.accent);
    _paintText(c, cap,
        font: _caption,
        size: 58 * u,
        color: _ivory,
        at: Offset(84 * u, 215 * u),
        align: TextAlign.left,
        maxWidth: width * 0.8,
        shadow: true);
  }

  void _blurFit(Canvas c, ui.Image photo, String? cap) {
    _blurredBackdrop(c, photo, darken: 0.38);
    final box = Rect.fromCenter(
      center: Offset(width / 2, height * 0.46),
      width: width * 0.88,
      height: height * 0.7,
    );
    final r = _contain(photo, box);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(30 * u));
    _shadow(c, rr, 40 * u);
    c.save();
    c.clipRRect(rr);
    _cover(c, photo, r, _photoPaint());
    c.restore();
    c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * u
        ..color = const Color(0x40FFFFFF),
    );
    if (cap != null) {
      _paintText(c, cap,
          font: _caption, size: 54 * u, color: _ivory, at: Offset(width / 2, r.bottom + 48 * u), shadow: true);
    }
  }

  void _polaroid(Canvas c, ui.Image photo, int index, String? cap) {
    _paper(c, style.paper);
    _cornerDecor(c, index);
    final frameW = width * 0.8;
    final margin = 40 * u;
    final photoW = frameW - margin * 2;
    final photoH = photoW * 1.18;
    final frameH = photoH + margin + 200 * u;
    final center = Offset(width / 2, height * 0.48);
    final angle = (index.isEven ? -1 : 1) * (1.6 + (index % 3) * 0.9) * math.pi / 180;

    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    final frame = Rect.fromCenter(center: Offset.zero, width: frameW, height: frameH);
    final rr = RRect.fromRectAndRadius(frame, Radius.circular(6 * u));
    _shadow(c, rr, 34 * u, opacity: 0.35);
    c.drawRRect(rr, Paint()..color = const Color(0xFFFFFCF6));
    final pr = Rect.fromLTWH(frame.left + margin, frame.top + margin, photoW, photoH);
    _cover(c, photo, pr, _photoPaint());
    // băng dính giấy
    c.save();
    c.translate(0, frame.top);
    c.rotate(-angle * 2);
    c.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 230 * u, height: 62 * u), Paint()..color = const Color(0x99F6E7C8));
    c.restore();
    if (cap != null) {
      _paintText(c, cap,
          font: _caption, size: 66 * u, color: _ink, at: Offset(0, pr.bottom + 52 * u), maxWidth: photoW);
    }
    c.restore();
  }

  void _framed(Canvas c, ui.Image photo, String? cap) {
    final deep = style.deep;
    c.drawRect(
      _full,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, height.toDouble()),
          [Color.lerp(deep, const Color(0xFFFFFFFF), 0.08)!, Color.lerp(deep, const Color(0xFF000000), 0.45)!],
        ),
    );
    _paperNoise(c, const Color(0xFFFFFFFF), 0.035);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = style.accent.withValues(alpha: 0.55)
      ..strokeWidth = 3 * u;
    c.drawRect(_full.deflate(40 * u), border);
    c.drawRect(_full.deflate(54 * u), border..strokeWidth = 1.5 * u);
    _frameOrnaments(c);

    final pw = width * 0.8;
    final ph = pw * 1.25;
    final pr = Rect.fromCenter(center: Offset(width / 2, height * 0.47), width: pw, height: ph);
    _shadow(c, RRect.fromRectXY(pr, 0, 0), 40 * u, opacity: 0.55);
    _cover(c, photo, pr, _photoPaint());
    c.drawRect(
        pr.inflate(10 * u),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7 * u
          ..color = style.accent);
    c.drawRect(
        pr.inflate(24 * u),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * u
          ..color = style.accent.withValues(alpha: 0.7));
    for (final p in [pr.topLeft, pr.topRight, pr.bottomLeft, pr.bottomRight]) {
      _diamond(c, p, 22 * u, style.accent);
    }
    if (cap != null) {
      _paintText(c, cap,
          font: _caption,
          size: 52 * u,
          color: style.accent,
          at: Offset(width / 2, pr.bottom + 70 * u),
          letterSpacing: 2 * u);
    }
  }

  // ---------------------------------------------------------------------------
  // Mở đầu / kết thúc
  // ---------------------------------------------------------------------------

  Future<ui.Image> introScene({
    ui.Image? background,
    required String eyebrow,
    required String title,
    required String subtitle,
  }) {
    return _record((c) {
      _moodBackground(c, background, strength: 0.55);
      final cx = width / 2;
      var y = height * 0.5;
      if (eyebrow.isNotEmpty) {
        c.drawRect(Rect.fromCenter(center: Offset(cx, y), width: 90 * u, height: 4 * u), Paint()..color = style.accent);
        y += 34 * u;
        y += _paintText(c, eyebrow.toUpperCase(),
            font: 'BeVietnamPro',
            size: 34 * u,
            color: style.accent,
            at: Offset(cx, y),
            weight: FontWeight.w600,
            letterSpacing: 7 * u,
            shadow: true);
        y += 18 * u;
      }
      y += _paintFitted(c, title, font: _title, maxSize: 190 * u, minSize: 90 * u, maxLines: 2, color: _ivory, top: y);
      if (subtitle.isNotEmpty) {
        y += 22 * u;
        _paintText(c, subtitle,
            font: 'BeVietnamPro',
            size: 48 * u,
            color: _ivory.withValues(alpha: 0.88),
            at: Offset(cx, y),
            weight: FontWeight.w500,
            maxWidth: width * 0.84,
            shadow: true);
      }
    });
  }

  Future<ui.Image> outroScene({
    ui.Image? background,
    required String message,
    required String footer,
  }) {
    return _record((c) {
      if (background != null) {
        _blurredBackdrop(c, background, darken: 0.62);
      } else {
        _moodBackground(c, null, strength: 0.7);
      }
      final h = _measureFitted(message, font: _title, maxSize: 150 * u, minSize: 70 * u, maxLines: 4);
      var y = height * 0.47 - h / 2;
      y +=
          _paintFitted(c, message, font: _title, maxSize: 150 * u, minSize: 70 * u, maxLines: 4, color: _ivory, top: y);
      if (footer.isNotEmpty) {
        y += 56 * u;
        c.drawRect(
            Rect.fromCenter(center: Offset(width / 2, y), width: 90 * u, height: 4 * u), Paint()..color = style.accent);
        _paintText(c, footer.toUpperCase(),
            font: 'BeVietnamPro',
            size: 32 * u,
            color: style.accent,
            at: Offset(width / 2, y + 30 * u),
            weight: FontWeight.w600,
            letterSpacing: 7 * u,
            shadow: true);
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Lớp hạt & watermark (vẽ ở độ phân giải VIDEO, không phải 1080x1920)
  // ---------------------------------------------------------------------------

  /// Dải hạt cao 2 lần khung hình, tuần hoàn theo chu kỳ [tileHeight] để FFmpeg
  /// cuộn liên tục mà không thấy chỗ nối.
  static Future<ui.Image> particleStrip(
    ParticleKind kind, {
    required int width,
    required int tileHeight,
    int seed = 7,
  }) {
    final rnd = math.Random(seed);
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    final u = width / 720;
    final (count, base) = switch (kind) {
      ParticleKind.snow => (42, 26.0),
      ParticleKind.confetti => (34, 30.0),
      ParticleKind.sparkles => (22, 34.0),
      ParticleKind.stars => (16, 38.0),
      ParticleKind.hearts => (12, 50.0),
      ParticleKind.lanterns => (4, 64.0),
      ParticleKind.balloons => (6, 78.0),
      ParticleKind.fireworks => (3, 58.0),
      ParticleKind.none => (0, 0.0),
      _ => (16, 56.0),
    };
    final edgesOnly = {ParticleKind.lanterns, ParticleKind.balloons, ParticleKind.fireworks}.contains(kind);
    for (var i = 0; i < count; i++) {
      final size = base * u * (0.65 + rnd.nextDouble() * 0.55);
      final double x;
      if (edgesOnly || rnd.nextDouble() < 0.6) {
        final side = rnd.nextBool();
        final band = width * (edgesOnly ? 0.2 : 0.28);
        x = side ? rnd.nextDouble() * band : width - rnd.nextDouble() * band;
      } else {
        x = rnd.nextDouble() * width;
      }
      final y = (i + rnd.nextDouble()) * tileHeight / count;
      final state = rnd.nextInt(1 << 30);
      // Vẽ ở 4 vị trí cách nhau tileHeight -> ảnh tuần hoàn tuyệt đối.
      for (final dy in [-tileHeight, 0, tileHeight, 2 * tileHeight]) {
        Deco.particle(c, kind, Offset(x, y + dy), size, math.Random(state));
      }
    }
    return recorder.endRecording().toImage(width, tileHeight * 2);
  }

  /// "TuKA" nhỏ cho bản miễn phí (ảnh nhỏ, FFmpeg đặt ở góc).
  static Future<ui.Image> watermark({required int videoWidth}) {
    final u = videoWidth / 720;
    final tp = TextPainter(
      text: TextSpan(
        text: 'TuKA',
        style: TextStyle(
          fontFamily: 'NotoSerifDisplay',
          fontSize: 30 * u,
          color: const Color(0xD9F7EDE2),
          shadows: const [Shadow(blurRadius: 8, color: Color(0x99000000))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = (tp.width + 24 * u).ceil();
    final h = (tp.height + 16 * u).ceil();
    final recorder = ui.PictureRecorder();
    tp.paint(Canvas(recorder), Offset(12 * u, 8 * u));
    return recorder.endRecording().toImage(w, h);
  }

  // ---------------------------------------------------------------------------
  // Lưu file
  // ---------------------------------------------------------------------------

  /// PNG (giữ kênh trong suốt) – dùng cho lớp hạt và watermark.
  static Future<File> savePng(ui.Image img, String path) async {
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return File(path).writeAsBytes(data!.buffer.asUint8List(), flush: true);
  }

  /// RGBA thô (không nén) – nhanh hơn PNG nhiều; FFmpeg đọc bằng -f rawvideo.
  static Future<File> saveRaw(ui.Image img, String path) async {
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    return File(path).writeAsBytes(data!.buffer.asUint8List(), flush: true);
  }

  static Future<Uint8List> pngBytes(ui.Image img) async {
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return data!.buffer.asUint8List();
  }

  /// Giải mã ảnh, thu nhỏ để cạnh dài không quá [maxSide].
  static Future<ui.Image> decode(Uint8List bytes, {int maxSide = 1920}) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final desc = await ui.ImageDescriptor.encoded(buffer);
    final w = desc.width;
    final h = desc.height;
    final scale = math.min(1.0, maxSide / math.max(w, h));
    final codec = await desc.instantiateCodec(
      targetWidth: (w * scale).round(),
      targetHeight: (h * scale).round(),
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    desc.dispose();
    buffer.dispose();
    return frame.image;
  }

  // ---------------------------------------------------------------------------
  // Trợ giúp vẽ
  // ---------------------------------------------------------------------------

  Future<ui.Image> _record(void Function(Canvas c) draw) {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder, _full);
    draw(c);
    final picture = recorder.endRecording();
    return picture.toImage(width, height).whenComplete(picture.dispose);
  }

  Paint _photoPaint() => Paint()
    ..filterQuality = FilterQuality.high
    ..isAntiAlias = true
    ..colorFilter = _gradeFilter(style.grade);

  /// Vẽ ảnh phủ kín [dst], cắt giữa (ảnh dọc lệch lên trên một chút để giữ mặt người).
  static void _cover(Canvas c, ui.Image img, Rect dst, Paint paint) {
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    final scale = math.max(dst.width / iw, dst.height / ih);
    final sw = dst.width / scale;
    final sh = dst.height / scale;
    final sx = (iw - sw) / 2;
    final sy = (ih - sh) * (ih > iw ? 0.38 : 0.5);
    c.drawImageRect(img, Rect.fromLTWH(sx, sy, sw, sh), dst, paint);
  }

  static Rect _contain(ui.Image img, Rect box) {
    final scale = math.min(box.width / img.width, box.height / img.height);
    return Rect.fromCenter(center: box.center, width: img.width * scale, height: img.height * scale);
  }

  void _blurredBackdrop(Canvas c, ui.Image img, {required double darken}) {
    final sigma = 46 * u;
    c.saveLayer(
        _full, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp));
    _cover(c, img, _full, _photoPaint());
    c.restore();
    c.drawRect(_full, Paint()..color = Color.lerp(style.deep, const Color(0xFF000000), 0.5)!.withValues(alpha: darken));
    _vignette(c, 0.35);
  }

  /// Nền cho cảnh mở đầu/kết thúc: ảnh mẫu (nếu có) phủ gradient màu dịp lễ.
  void _moodBackground(Canvas c, ui.Image? img, {required double strength}) {
    if (img != null) {
      _cover(c, img, _full, Paint()..filterQuality = FilterQuality.high);
    } else {
      c.drawRect(
        _full,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(width / 2, height * 0.35),
            height * 0.8,
            [
              Color.lerp(style.deep, const Color(0xFFFFFFFF), 0.12)!,
              Color.lerp(style.deep, const Color(0xFF000000), 0.6)!
            ],
          ),
      );
      final rnd = math.Random(3);
      for (var i = 0; i < 9; i++) {
        Deco.particle(
          c,
          style.particles == ParticleKind.none ? ParticleKind.sparkles : style.particles,
          Offset(rnd.nextDouble() * width, rnd.nextDouble() * height * 0.45),
          (60 + rnd.nextDouble() * 50) * u,
          rnd,
        );
      }
    }
    c.drawRect(
      _full,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, height * 0.2),
          Offset(0, height.toDouble()),
          [
            const Color(0x00000000),
            Color.lerp(style.deep, const Color(0xFF000000), 0.55)!.withValues(alpha: strength + 0.3),
          ],
        ),
    );
    _vignette(c, 0.3);
  }

  void _paper(Canvas c, Color paper) {
    c.drawRect(
      _full,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(width / 2, height * 0.45),
          height * 0.75,
          [paper, Color.lerp(paper, const Color(0xFF6B4A2B), 0.18)!],
        ),
    );
    _paperNoise(c, const Color(0xFF6B4A2B), 0.05);
  }

  void _paperNoise(Canvas c, Color color, double alpha) {
    final rnd = math.Random(11);
    final p = Paint()..color = color.withValues(alpha: alpha);
    for (var i = 0; i < 2600; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * width, rnd.nextDouble() * height), (0.8 + rnd.nextDouble() * 1.6) * u, p);
    }
  }

  void _cornerDecor(Canvas c, int index) {
    final kind = switch (style.particles) {
      ParticleKind.none || ParticleKind.sparkles || ParticleKind.stars || ParticleKind.fireworks => ParticleKind.petals,
      ParticleKind.snow || ParticleKind.confetti => style.particles,
      final k => k,
    };
    final rnd = math.Random(20 + index);
    void cluster(Offset at) {
      for (var i = 0; i < 4; i++) {
        Deco.particle(c, kind, at + Offset((rnd.nextDouble() - 0.5) * 220 * u, (rnd.nextDouble() - 0.5) * 160 * u),
            (90 + rnd.nextDouble() * 50) * u, rnd);
      }
    }

    cluster(Offset(120 * u, 150 * u));
    cluster(Offset(width - 120 * u, height - 170 * u));
  }

  void _frameOrnaments(Canvas c) {
    if (style.particles == ParticleKind.lanterns) {
      Deco.lantern(c, Offset(150 * u, 210 * u), 190 * u);
      Deco.lantern(c, Offset(width - 150 * u, 250 * u), 160 * u);
      return;
    }
    final kind = switch (style.particles) {
      ParticleKind.peach ||
      ParticleKind.apricot ||
      ParticleKind.snow ||
      ParticleKind.hearts ||
      ParticleKind.balloons =>
        style.particles,
      ParticleKind.stars || ParticleKind.sparkles || ParticleKind.fireworks => ParticleKind.stars,
      _ => ParticleKind.petals,
    };
    final rnd = math.Random(5);
    for (final at in [Offset(110 * u, 140 * u), Offset(width - 110 * u, height - 150 * u)]) {
      for (var i = 0; i < 3; i++) {
        Deco.particle(c, kind, at + Offset((rnd.nextDouble() - 0.5) * 170 * u, (rnd.nextDouble() - 0.5) * 120 * u),
            (100 + rnd.nextDouble() * 40) * u, rnd);
      }
    }
  }

  void _diamond(Canvas c, Offset at, double r, Color color) {
    c.drawPath(
      Path()
        ..moveTo(at.dx, at.dy - r)
        ..lineTo(at.dx + r, at.dy)
        ..lineTo(at.dx, at.dy + r)
        ..lineTo(at.dx - r, at.dy)
        ..close(),
      Paint()..color = color,
    );
  }

  void _vignette(Canvas c, double opacity) {
    c.drawRect(
      _full,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(width / 2, height / 2),
          height * 0.72,
          [const Color(0x00000000), Color.fromRGBO(0, 0, 0, opacity)],
          [0.55, 1],
        ),
    );
  }

  void _shadow(Canvas c, RRect rr, double blur, {double opacity = 0.5}) {
    c.drawRRect(
      rr.shift(Offset(0, blur * 0.45)),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 0.5),
    );
  }

  /// Vẽ chữ, [at] là điểm giữa-trên (align center) hoặc trái-trên. Trả về chiều cao.
  double _paintText(
    Canvas c,
    String text, {
    required String font,
    required double size,
    required Color color,
    required Offset at,
    TextAlign align = TextAlign.center,
    FontWeight weight = FontWeight.w400,
    double letterSpacing = 0,
    double? maxWidth,
    int maxLines = 2,
    bool shadow = false,
  }) {
    final tp = _painter(text, font, size, color, weight, letterSpacing, maxLines, align, shadow)
      ..layout(maxWidth: maxWidth ?? width * 0.86);
    final dx = align == TextAlign.center ? at.dx - tp.width / 2 : at.dx;
    tp.paint(c, Offset(dx, at.dy));
    return tp.height;
  }

  TextPainter _painter(String text, String font, double size, Color color, FontWeight weight, double letterSpacing,
      int maxLines, TextAlign align, bool shadow) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: font,
          fontSize: size,
          height: 1.18,
          color: color,
          fontWeight: weight,
          letterSpacing: letterSpacing,
          shadows: shadow ? [Shadow(blurRadius: 18 * u, color: const Color(0xB3000000))] : null,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    );
  }

  /// Cỡ chữ lớn nhất trong [minSize..maxSize] mà chữ vừa [maxLines] dòng.
  TextPainter _fit(String text, String font, double maxSize, double minSize, int maxLines, Color color) {
    var size = maxSize;
    while (true) {
      final tp = _painter(text, font, size, color, FontWeight.w400, 0, maxLines + 1, TextAlign.center, true)
        ..layout(maxWidth: width * 0.84);
      final lines = tp.computeLineMetrics().length;
      if ((lines <= maxLines && !tp.didExceedMaxLines) || size <= minSize) {
        return _painter(text, font, size, color, FontWeight.w400, 0, maxLines, TextAlign.center, true)
          ..layout(maxWidth: width * 0.84);
      }
      size *= 0.9;
    }
  }

  double _measureFitted(String text,
          {required String font, required double maxSize, required double minSize, required int maxLines}) =>
      _fit(text, font, maxSize, minSize, maxLines, _ivory).height;

  double _paintFitted(Canvas c, String text,
      {required String font,
      required double maxSize,
      required double minSize,
      required int maxLines,
      required Color color,
      required double top}) {
    final tp = _fit(text, font, maxSize, minSize, maxLines, color);
    tp.paint(c, Offset((width - tp.width) / 2, top));
    return tp.height;
  }

  // ---------------------------------------------------------------------------
  // Chỉnh màu
  // ---------------------------------------------------------------------------

  static ColorFilter? _gradeFilter(ColorGrade g) => switch (g) {
        ColorGrade.none => null,
        ColorGrade.warm => const ColorFilter.matrix([
            1.07, 0, 0, 0, 8, //
            0, 1.01, 0, 0, 3,
            0, 0, 0.9, 0, -4,
            0, 0, 0, 1, 0,
          ]),
        ColorGrade.vivid => ColorFilter.matrix(_saturation(1.3, contrast: 1.06)),
        ColorGrade.vintage => const ColorFilter.matrix([
            0.82, 0.22, 0.05, 0, 14, //
            0.12, 0.8, 0.07, 0, 10,
            0.08, 0.16, 0.62, 0, 8,
            0, 0, 0, 1, 0,
          ]),
        ColorGrade.soft => ColorFilter.matrix(_saturation(0.9, contrast: 0.9, lift: 16)),
        ColorGrade.cool => const ColorFilter.matrix([
            0.95, 0, 0, 0, 0, //
            0, 1.0, 0, 0, 3,
            0, 0, 1.07, 0, 10,
            0, 0, 0, 1, 0,
          ]),
        ColorGrade.mono => ColorFilter.matrix(_saturation(0, contrast: 1.08)),
      };

  static List<double> _saturation(double s, {double contrast = 1, double lift = 0}) {
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
    final off = lift + 128 * (1 - contrast);
    return [
      (sr + s) * contrast,
      sg * contrast,
      sb * contrast,
      0,
      off,
      sr * contrast,
      (sg + s) * contrast,
      sb * contrast,
      0,
      off,
      sr * contrast,
      sg * contrast,
      (sb + s) * contrast,
      0,
      off,
      0,
      0,
      0,
      1,
      0,
    ];
  }
}
