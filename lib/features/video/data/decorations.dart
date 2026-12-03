// ============================================================================
// Decorations – họa tiết vẽ bằng code (Canvas) cho video
// ----------------------------------------------------------------------------
// Hoa đào, hoa mai, cánh hoa, đèn lồng, kim tuyến, pháo hoa, tuyết, tim,
// giấy màu, bóng bay, sao. Vẽ bằng code nên:
//   - không phụ thuộc file ảnh trên Storage (mẫu nào cũng có họa tiết),
//   - không vướng bản quyền hình (tài liệu mục 9),
//   - vẽ ở mọi kích thước, sắc nét.
// Dùng cho lớp hạt chuyển động (ParticleStrip) và họa tiết góc của khung ảnh.
// ============================================================================

import 'dart:math' as math;
import 'dart:ui';

import '../domain/video_style.dart';

abstract final class Deco {
  static Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;

  static void _glow(Canvas c, Offset at, double r, Color color) {
    c.drawCircle(
      at,
      r,
      Paint()..shader = Gradient.radial(at, r, [color, color.withValues(alpha: 0)]),
    );
  }

  /// Hoa 5 cánh (đào: hồng, mai: vàng).
  static void blossom(Canvas c, Offset at, double r, double angle, Color petal, Color center) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    final p = _fill(petal);
    final edge = _fill(Color.lerp(petal, const Color(0xFFFFFFFF), 0.35)!);
    for (var i = 0; i < 5; i++) {
      c.save();
      c.rotate(i * 2 * math.pi / 5);
      final rect = Rect.fromCenter(center: Offset(0, -r * 0.52), width: r * 0.78, height: r * 1.0);
      c.drawOval(rect, p);
      c.drawOval(rect.deflate(r * 0.16).shift(Offset(0, -r * 0.08)), edge..color = edge.color.withValues(alpha: 0.45));
      c.restore();
    }
    c.drawCircle(Offset.zero, r * 0.22, _fill(center));
    final dot = _fill(const Color(0xFFF2C45A));
    for (var i = 0; i < 7; i++) {
      final a = i * 2 * math.pi / 7;
      c.drawCircle(Offset(math.cos(a), math.sin(a)) * (r * 0.34), r * 0.065, dot);
    }
    c.restore();
  }

  /// Một cánh hoa rời (giọt nước dẹt).
  static void petal(Canvas c, Offset at, double size, double angle, Color color) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    final path = Path()
      ..moveTo(0, -size * 0.5)
      ..quadraticBezierTo(size * 0.42, -size * 0.1, 0, size * 0.5)
      ..quadraticBezierTo(-size * 0.42, -size * 0.1, 0, -size * 0.5)
      ..close();
    c.drawPath(path, _fill(color));
    c.restore();
  }

  /// Đèn lồng đỏ: thân bầu dục có gân, chóp vàng, tua rua, quầng sáng.
  static void lantern(Canvas c, Offset at, double h,
      {Color body = const Color(0xFFD7263D), Color gold = const Color(0xFFF2C45A)}) {
    final w = h * 0.82;
    _glow(c, at, h * 0.95, const Color(0x66FF9A3C));
    // dây treo
    c.drawLine(
        at.translate(0, -h * 0.75),
        at.translate(0, -h * 0.5),
        Paint()
          ..color = gold
          ..strokeWidth = h * 0.025);
    final bodyRect = Rect.fromCenter(center: at, width: w, height: h * 0.86);
    c.drawOval(
      bodyRect,
      Paint()
        ..shader = Gradient.radial(
          at.translate(-w * 0.12, -h * 0.1),
          w * 0.7,
          [Color.lerp(body, const Color(0xFFFFC46B), 0.45)!, body, Color.lerp(body, const Color(0xFF000000), 0.35)!],
          [0, 0.55, 1],
        ),
    );
    final rib = Paint()
      ..color = Color.lerp(body, const Color(0xFF000000), 0.4)!.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.018;
    for (final k in [-0.55, -0.22, 0.22, 0.55]) {
      c.drawArc(
        Rect.fromCenter(center: at, width: w * k.abs() * 2, height: h * 0.86),
        k < 0 ? math.pi / 2 : -math.pi / 2,
        math.pi,
        false,
        rib,
      );
    }
    final capH = h * 0.1;
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(0, -h * 0.44), width: w * 0.5, height: capH),
            Radius.circular(capH * 0.3)),
        _fill(gold));
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at.translate(0, h * 0.44), width: w * 0.5, height: capH),
            Radius.circular(capH * 0.3)),
        _fill(gold));
    final tassel = Paint()
      ..color = Color.lerp(body, const Color(0xFF000000), 0.1)!
      ..strokeWidth = h * 0.02;
    for (var i = -2; i <= 2; i++) {
      c.drawLine(at.translate(i * w * 0.04, h * 0.49), at.translate(i * w * 0.06, h * 0.78), tassel);
    }
  }

  /// Ngôi sao 4 cánh lấp lánh.
  static void sparkle(Canvas c, Offset at, double r, Color color) {
    _glow(c, at, r * 1.6, color.withValues(alpha: 0.35));
    final path = Path()
      ..moveTo(at.dx, at.dy - r)
      ..quadraticBezierTo(at.dx, at.dy, at.dx + r, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + r)
      ..quadraticBezierTo(at.dx, at.dy, at.dx - r, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - r)
      ..close();
    c.drawPath(path, _fill(color));
  }

  /// Sao 5 cánh.
  static void star(Canvas c, Offset at, double r, double angle, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.45;
      final a = angle - math.pi / 2 + i * math.pi / 5;
      final p = at + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    _glow(c, at, r * 1.8, color.withValues(alpha: 0.3));
    c.drawPath(path, _fill(color));
  }

  /// Chùm pháo hoa: các tia tỏa tròn, đầu tia có chấm sáng.
  static void firework(Canvas c, Offset at, double r, Color color, math.Random rnd) {
    _glow(c, at, r * 0.9, color.withValues(alpha: 0.25));
    final rays = 18 + rnd.nextInt(8);
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays + rnd.nextDouble() * 0.12;
      final len = r * (0.7 + rnd.nextDouble() * 0.3);
      final from = at + Offset(math.cos(a), math.sin(a)) * (r * 0.18);
      final to = at + Offset(math.cos(a), math.sin(a)) * len;
      c.drawLine(
        from,
        to,
        Paint()
          ..shader = Gradient.linear(from, to, [color.withValues(alpha: 0), color])
          ..strokeWidth = r * 0.03
          ..strokeCap = StrokeCap.round,
      );
      c.drawCircle(to, r * 0.035, _fill(const Color(0xFFFFF3D6)));
    }
  }

  /// Bông tuyết: chấm mềm hoặc hình 6 cánh.
  static void snowflake(Canvas c, Offset at, double r, bool crystal) {
    if (!crystal) {
      _glow(c, at, r, const Color(0xE6FFFFFF));
      return;
    }
    final p = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = r * 0.14
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      final d = Offset(math.cos(a), math.sin(a));
      c.drawLine(at, at + d * r, p);
      final mid = at + d * (r * 0.6);
      final n1 = Offset(math.cos(a + 0.7), math.sin(a + 0.7)) * (r * 0.3);
      final n2 = Offset(math.cos(a - 0.7), math.sin(a - 0.7)) * (r * 0.3);
      c.drawLine(mid, mid + n1, p);
      c.drawLine(mid, mid + n2, p);
    }
  }

  static void heart(Canvas c, Offset at, double s, double angle, Color color) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    final path = Path()
      ..moveTo(0, s * 0.35)
      ..cubicTo(-s * 0.9, -s * 0.2, -s * 0.35, -s * 0.85, 0, -s * 0.35)
      ..cubicTo(s * 0.35, -s * 0.85, s * 0.9, -s * 0.2, 0, s * 0.35)
      ..close();
    c.drawPath(path, _fill(color));
    c.drawCircle(Offset(-s * 0.22, -s * 0.32), s * 0.09, _fill(const Color(0x66FFFFFF)));
    c.restore();
  }

  static void confetti(Canvas c, Offset at, double s, double angle, Color color, bool round) {
    if (round) {
      c.drawCircle(at, s * 0.35, _fill(color));
      return;
    }
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.42), _fill(color));
    c.restore();
  }

  static void balloon(Canvas c, Offset at, double r, Color color) {
    final rect = Rect.fromCenter(center: at, width: r * 1.7, height: r * 2.05);
    c.drawPath(
      Path()
        ..moveTo(at.dx, rect.bottom)
        ..quadraticBezierTo(at.dx - r * 0.25, rect.bottom + r * 0.8, at.dx + r * 0.1, rect.bottom + r * 1.7),
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.04,
    );
    c.drawOval(
      rect,
      Paint()
        ..shader = Gradient.radial(
          at.translate(-r * 0.3, -r * 0.4),
          r * 1.3,
          [Color.lerp(color, const Color(0xFFFFFFFF), 0.5)!, color, Color.lerp(color, const Color(0xFF000000), 0.25)!],
          [0, 0.5, 1],
        ),
    );
    c.drawPath(
      Path()
        ..moveTo(at.dx - r * 0.12, rect.bottom + r * 0.12)
        ..lineTo(at.dx + r * 0.12, rect.bottom + r * 0.12)
        ..lineTo(at.dx, rect.bottom - r * 0.02)
        ..close(),
      _fill(color),
    );
  }

  /// Vẽ MỘT hạt của loại [kind] (dùng cho lớp hạt và họa tiết góc).
  static void particle(Canvas c, ParticleKind kind, Offset at, double size, math.Random rnd) {
    final angle = rnd.nextDouble() * math.pi * 2;
    switch (kind) {
      case ParticleKind.none:
        return;
      case ParticleKind.peach:
        rnd.nextDouble() < 0.55
            ? blossom(c, at, size * 0.55, angle, const Color(0xF2F7A1B5), const Color(0xFFC2185B))
            : petal(c, at, size * 0.5, angle, const Color(0xE6F9B8C8));
      case ParticleKind.apricot:
        rnd.nextDouble() < 0.55
            ? blossom(c, at, size * 0.55, angle, const Color(0xF2FFD23F), const Color(0xFFE07A00))
            : petal(c, at, size * 0.5, angle, const Color(0xE6FFE07A));
      case ParticleKind.petals:
        petal(c, at, size * 0.55, angle,
            [const Color(0xE6F7A1B5), const Color(0xE6FFFFFF), const Color(0xE6E8B4F0)][rnd.nextInt(3)]);
      case ParticleKind.phoenix:
        petal(c, at, size * 0.55, angle,
            [const Color(0xF2E2492F), const Color(0xF2FF6B3D), const Color(0xE6F2994A)][rnd.nextInt(3)]);
      case ParticleKind.lanterns:
        lantern(c, at, size * 1.3);
      case ParticleKind.sparkles:
        sparkle(c, at, size * 0.32, rnd.nextBool() ? const Color(0xFFFFE08A) : const Color(0xFFFFF7E0));
      case ParticleKind.stars:
        star(c, at, size * 0.28, angle, const Color(0xFFFFE08A));
      case ParticleKind.fireworks:
        firework(c, at, size * 1.6,
            [const Color(0xFFFFD56B), const Color(0xFFFF6B6B), const Color(0xFFF7A1B5)][rnd.nextInt(3)], rnd);
      case ParticleKind.snow:
        snowflake(c, at, size * (rnd.nextBool() ? 0.18 : 0.3), rnd.nextDouble() < 0.4);
      case ParticleKind.hearts:
        heart(c, at, size * 0.55, angle * 0.15 - 0.15,
            [const Color(0xE6E84A72), const Color(0xE6FF8FAB), const Color(0xE6C2185B)][rnd.nextInt(3)]);
      case ParticleKind.confetti:
        confetti(
            c, at, size * 0.45, angle, _confettiColors[rnd.nextInt(_confettiColors.length)], rnd.nextDouble() < 0.3);
      case ParticleKind.balloons:
        balloon(c, at, size * 0.6, _confettiColors[rnd.nextInt(_confettiColors.length)]);
    }
  }

  static const _confettiColors = [
    Color(0xFFFF6B6B),
    Color(0xFFFFD56B),
    Color(0xFF4ECDC4),
    Color(0xFF7B8CFF),
    Color(0xFFFF9FF3),
    Color(0xFF8FD19E),
  ];
}
