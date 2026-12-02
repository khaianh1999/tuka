// ============================================================================
// TextOverlayPainter – vẽ chữ thành ảnh PNG trong suốt bằng Flutter
// ----------------------------------------------------------------------------
// Vì sao không để FFmpeg vẽ chữ (drawtext)? Vì drawtext hay lỗi dấu tiếng
// Việt và khó chỉnh font. Flutter vẽ chữ chuẩn, dùng đúng font của app, rồi
// FFmpeg chỉ việc chồng ảnh PNG này lên video.
// ============================================================================

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

abstract final class TextOverlayPainter {
  /// Vẽ [text] ở 1/3 dưới khung, có bóng mờ để đọc được trên mọi nền.
  static Future<File> renderToPng({
    required String text,
    required int width,
    required int height,
    required String outputPath,
    String fontFamily = 'BeVietnamPro',
    Color color = const Color(0xFFF7EDE2),
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final fontSize = width * 0.075;

    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          height: 1.15,
          color: color,
          fontWeight: FontWeight.w600,
          shadows: const [Shadow(blurRadius: 18, color: Color(0xB3000000))],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: width * 0.84);

    final dx = (width - painter.width) / 2;
    final dy = height * 0.72 - painter.height / 2;
    painter.paint(canvas, Offset(dx, dy));

    final image = await recorder.endRecording().toImage(width, height);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(outputPath);
    await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
    return file;
  }

  /// Watermark "TuKA" nhỏ ở góc dưới phải cho bản miễn phí.
  static Future<File> renderWatermarkPng({
    required int width,
    required int height,
    required String outputPath,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = TextPainter(
      text: TextSpan(
        text: 'TuKA',
        style: TextStyle(
          fontFamily: 'NotoSerifDisplay',
          fontSize: width * 0.04,
          color: const Color(0xCCF7EDE2),
          shadows: const [Shadow(blurRadius: 8, color: Color(0x99000000))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(width - painter.width - width * 0.04, height - painter.height - width * 0.05),
    );
    final image = await recorder.endRecording().toImage(width, height);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(outputPath);
    await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);
    return file;
  }
}
