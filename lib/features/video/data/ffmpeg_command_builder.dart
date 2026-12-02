// ============================================================================
// FfmpegCommandBuilder – dựng câu lệnh FFmpeg cho video slideshow
// ----------------------------------------------------------------------------
// Tách riêng khỏi phần chạy FFmpeg để: (1) viết unit test được,
// (2) in nguyên câu lệnh ra log khi debug, copy chạy thử trên máy tính.
//
// Cấu trúc video:
//   ảnh 1 --xfade--> ảnh 2 --xfade--> ... ảnh N  (+ khung trang trí)
//   + lớp chữ PNG (do Flutter vẽ, chuẩn dấu tiếng Việt) hiện ở cảnh cuối
//   + nhạc nền (nếu có), mờ dần 1.5 giây cuối
//
// Thời lượng: N*d - (N-1)*t, với d = giây mỗi ảnh, t = giây chuyển cảnh.
// offset của lần xfade thứ k (bắt đầu từ 1) = k*(d - t).
//
// Bộ mã hóa: dùng phần cứng của máy (h264_mediacodec trên Android,
// h264_videotoolbox trên iOS) vì bản build LGPL không có libx264.
// ============================================================================

import 'package:flutter/foundation.dart';

@immutable
class SlideshowSpec {
  const SlideshowSpec({
    required this.photoPaths,
    required this.outputPath,
    required this.width,
    required this.height,
    required this.secondsPerPhoto,
    required this.transitionSeconds,
    required this.transition,
    required this.encoder,
    this.textOverlayPath,
    this.frameOverlayPath,
    this.watermarkOverlayPath,
    this.musicPath,
    this.fps = 30,
    this.bitrate = '4M',
  });

  final List<String> photoPaths;
  final String outputPath;
  final int width;
  final int height;
  final double secondsPerPhoto;
  final double transitionSeconds;
  final String transition;

  /// 'h264_mediacodec' | 'h264_videotoolbox' | 'mpeg4' (dự phòng).
  final String encoder;

  /// PNG trong suốt cùng kích thước video, chứa lời nhắn cảnh cuối.
  final String? textOverlayPath;

  /// PNG trong suốt: khung trang trí phủ suốt video (vd viền hoa đào).
  final String? frameOverlayPath;

  /// PNG trong suốt chứa chữ "TuKA" nhỏ ở góc (bản miễn phí), phủ suốt video.
  final String? watermarkOverlayPath;
  final String? musicPath;
  final int fps;
  final String bitrate;

  SlideshowSpec copyWith({String? encoder}) => SlideshowSpec(
        photoPaths: photoPaths,
        outputPath: outputPath,
        width: width,
        height: height,
        secondsPerPhoto: secondsPerPhoto,
        transitionSeconds: transitionSeconds,
        transition: transition,
        encoder: encoder ?? this.encoder,
        textOverlayPath: textOverlayPath,
        frameOverlayPath: frameOverlayPath,
        watermarkOverlayPath: watermarkOverlayPath,
        musicPath: musicPath,
        fps: fps,
        bitrate: bitrate,
      );

  double get totalSeconds =>
      photoPaths.length * secondsPerPhoto -
      (photoPaths.length - 1) * transitionSeconds;
}

abstract final class FfmpegCommandBuilder {
  static String _f(double v) => v.toStringAsFixed(3);

  /// Trả về danh sách tham số (không gồm chữ "ffmpeg").
  static List<String> build(SlideshowSpec s) {
    assert(s.photoPaths.length >= 2, 'Cần ít nhất 2 ảnh');
    final n = s.photoPaths.length;
    final d = s.secondsPerPhoto;
    final t = s.transitionSeconds;
    final args = <String>['-y'];

    // ---- Đầu vào: mỗi ảnh lặp thành một đoạn dài d giây -------------------
    for (final p in s.photoPaths) {
      args.addAll(['-loop', '1', '-t', _f(d), '-i', p]);
    }
    var nextInput = n;
    int? frameIdx;
    int? textIdx;
    int? markIdx;
    int? musicIdx;
    if (s.frameOverlayPath != null) {
      args.addAll(['-loop', '1', '-i', s.frameOverlayPath!]);
      frameIdx = nextInput++;
    }
    if (s.textOverlayPath != null) {
      args.addAll(['-loop', '1', '-i', s.textOverlayPath!]);
      textIdx = nextInput++;
    }
    if (s.watermarkOverlayPath != null) {
      args.addAll(['-loop', '1', '-i', s.watermarkOverlayPath!]);
      markIdx = nextInput++;
    }
    if (s.musicPath != null) {
      args.addAll(['-i', s.musicPath!]);
      musicIdx = nextInput++;
    }

    // ---- filter_complex ----------------------------------------------------
    final f = StringBuffer();
    // 1) Chuẩn hóa từng ảnh: phóng cho phủ kín khung rồi cắt giữa, đặt fps.
    for (var i = 0; i < n; i++) {
      f.write('[$i:v]scale=${s.width}:${s.height}:'
          'force_original_aspect_ratio=increase,'
          'crop=${s.width}:${s.height},setsar=1,fps=${s.fps},'
          'format=yuv420p[v$i];');
    }
    // 2) Nối bằng xfade.
    var last = 'v0';
    for (var k = 1; k < n; k++) {
      final out = 'x$k';
      f.write('[$last][v$k]xfade=transition=${s.transition}:'
          'duration=${_f(t)}:offset=${_f(k * (d - t))}[$out];');
      last = out;
    }
    // 3) Khung trang trí phủ suốt video.
    if (frameIdx != null) {
      f.write('[$frameIdx:v]scale=${s.width}:${s.height}[fr];'
          '[$last][fr]overlay=0:0:shortest=1[vf];');
      last = 'vf';
    }
    // 4) Lời nhắn hiện từ đầu ảnh cuối.
    if (textIdx != null) {
      final start = (n - 1) * (d - t);
      f.write('[$textIdx:v]scale=${s.width}:${s.height}[tx];'
          "[$last][tx]overlay=0:0:shortest=1:enable='gte(t,${_f(start)})'[vt];");
      last = 'vt';
    }
    // 5) Watermark bản miễn phí, phủ suốt video.
    if (markIdx != null) {
      f.write('[$markIdx:v]scale=${s.width}:${s.height}[wm];'
          '[$last][wm]overlay=0:0:shortest=1[vw];');
      last = 'vw';
    }
    f.write('[$last]format=yuv420p[vout]');

    args.addAll(['-filter_complex', f.toString(), '-map', '[vout]']);

    // ---- Âm thanh ----------------------------------------------------------
    final total = s.totalSeconds;
    if (musicIdx != null) {
      final fadeStart = (total - 1.5).clamp(0, total);
      args.addAll([
        '-map', '$musicIdx:a',
        '-af', 'afade=t=out:st=${_f(fadeStart.toDouble())}:d=1.5',
        '-c:a', 'aac', '-b:a', '160k',
      ]);
    }

    // ---- Mã hóa đầu ra -----------------------------------------------------
    args.addAll([
      '-c:v', s.encoder,
      if (s.encoder == 'libx264') ...['-preset', 'veryfast', '-pix_fmt', 'yuv420p'],
      '-b:v', s.bitrate,
      '-r', '${s.fps}',
      '-t', _f(total),
      '-movflags', '+faststart',
      s.outputPath,
    ]);
    return args;
  }

  /// Chuỗi lệnh đầy đủ để in log / copy chạy thử trên máy tính.
  static String debugString(SlideshowSpec s) => 'ffmpeg ${build(s).map((a) {
        return a.contains(' ') || a.contains(';') || a.contains("'")
            ? '"$a"'
            : a;
      }).join(' ')}';
}
