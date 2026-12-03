// ============================================================================
// FfmpegCommandBuilder – dựng câu lệnh FFmpeg cho video slideshow (v2)
// ----------------------------------------------------------------------------
// Tách riêng khỏi phần chạy FFmpeg để: (1) viết unit test được,
// (2) in nguyên câu lệnh ra log khi debug, copy chạy thử trên máy tính.
//
// Mỗi cảnh (mở đầu, từng ảnh, kết thúc) là MỘT ảnh 1080x1920 đã được Flutter
// vẽ sẵn bố cục/khung/chữ (xem SceneComposer). FFmpeg chỉ làm phần động:
//
//   cảnh 0 --xfade(kiểu 1)--> cảnh 1 --xfade(kiểu 2)--> ... cảnh M-1
//     mỗi cảnh: zoompan (phóng to / thu nhỏ / lia ngang / đứng yên)
//   + lớp hạt rơi hoặc bay lên (dải PNG tuần hoàn, cuộn theo thời gian)
//   + watermark "TuKA" nhỏ ở góc (bản miễn phí)
//   + nhạc nền: lặp nếu ngắn hơn video, hiện dần 1 giây đầu, tắt dần 2 giây cuối
//
// Thời lượng: tổng giây các cảnh - (M-1)*t. offset xfade thứ k = (thời điểm kết
// thúc chuỗi trước đó) - t. Mọi thời lượng được làm tròn theo khung hình (30fps)
// để zoompan và xfade khớp nhau tuyệt đối.
//
// Bộ mã hóa: phần cứng của máy (h264_mediacodec trên Android,
// h264_videotoolbox trên iOS) vì bản build LGPL không có libx264; dự phòng mpeg4.
// ============================================================================

import 'package:flutter/foundation.dart';

import '../domain/video_style.dart';

/// Chuyển động máy quay trong một cảnh.
enum SceneMotion { zoomIn, zoomOut, panLeft, panRight, gentleIn, still }

/// Chuyển động cho ảnh thứ [index] (0..N-1) theo phong cách của mẫu.
SceneMotion photoMotion(MotionStyle style, int index) => switch (style) {
      MotionStyle.kenBurns => index.isEven ? SceneMotion.zoomIn : SceneMotion.zoomOut,
      MotionStyle.zoomOut => SceneMotion.zoomOut,
      MotionStyle.pan => index.isEven ? SceneMotion.panRight : SceneMotion.panLeft,
      MotionStyle.gentle => SceneMotion.gentleIn,
      MotionStyle.still => SceneMotion.still,
    };

/// Tốc độ (px/giây ở 720p) và biên độ đung đưa của lớp hạt.
({double speed, double sway}) particleMotion(ParticleKind kind) => switch (kind) {
      ParticleKind.peach || ParticleKind.apricot || ParticleKind.petals => (speed: 60, sway: 14),
      ParticleKind.snow => (speed: 50, sway: 10),
      ParticleKind.confetti => (speed: 90, sway: 8),
      ParticleKind.lanterns => (speed: 35, sway: 6),
      ParticleKind.balloons => (speed: 70, sway: 10),
      ParticleKind.hearts => (speed: 45, sway: 12),
      ParticleKind.sparkles => (speed: 25, sway: 4),
      ParticleKind.stars => (speed: 15, sway: 0),
      ParticleKind.fireworks => (speed: 18, sway: 0),
      ParticleKind.phoenix => (speed: 30, sway: 10),
      ParticleKind.none => (speed: 0, sway: 0),
    };

/// Các kiểu xfade đã chạy thử thành công trên FFmpeg 8.0 của ffmpeg-kit (Android).
/// Kiểu lạ trong Firestore -> 'fade'.
const kSupportedTransitions = {
  'fade',
  'dissolve',
  'fadeblack',
  'fadewhite',
  'fadegrays',
  'circleopen',
  'circleclose',
  'radial',
  'zoomin',
  'slideleft',
  'slideright',
  'smoothleft',
  'smoothright',
  'smoothup',
  'smoothdown',
  'wipeleft',
  'wiperight',
  'wipeup',
  'wipedown',
  'horzopen',
  'vertopen',
  'diagtl',
  'diagbr',
  'hblur',
  'pixelize',
  'distance',
  'coverleft',
  'coverright',
  'revealleft',
  'revealright',
  'squeezeh',
  'squeezev',
};

/// Kiểu xfade làm FFmpeg 8.0 (bản trong ffmpeg-kit) crash (SIGSEGV trong
/// libavfilter, giết luôn app – không bắt lỗi được) -> thay bằng kiểu gần giống.
/// Đã tái hiện trên máy ảo Android: 'slideup' crash ở mọi định dạng điểm ảnh.
const kTransitionAliases = {
  'slideup': 'smoothup',
  'slidedown': 'smoothdown',
};

@immutable
class SceneInput {
  const SceneInput({
    required this.path,
    required this.seconds,
    this.motion = SceneMotion.gentleIn,
    this.rawWidth,
    this.rawHeight,
  });

  final String path;
  final double seconds;
  final SceneMotion motion;

  /// Có giá trị khi file là RGBA thô (nhanh hơn PNG nhiều khi Flutter xuất ra).
  final int? rawWidth;
  final int? rawHeight;
}

@immutable
class ParticleLayer {
  const ParticleLayer({
    required this.path,
    required this.rises,
    required this.speed,
    this.sway = 0,
    this.period = 1280,
  });

  /// PNG trong suốt cao 2*[period], tuần hoàn theo chu kỳ [period].
  final String path;
  final bool rises;

  /// px/giây.
  final double speed;

  /// Biên độ đung đưa ngang (px).
  final double sway;
  final int period;
}

@immutable
class SlideshowSpec {
  const SlideshowSpec({
    required this.scenes,
    required this.transitions,
    required this.transitionSeconds,
    required this.outputPath,
    required this.width,
    required this.height,
    required this.encoder,
    this.particles,
    this.watermarkPath,
    this.musicPath,
    this.fps = 30,
    this.bitrate = '4M',
  });

  final List<SceneInput> scenes;

  /// Kiểu chuyển cảnh giữa cảnh k-1 và k nằm ở transitions[(k-1) % length].
  final List<String> transitions;
  final double transitionSeconds;
  final String outputPath;
  final int width;
  final int height;

  /// 'h264_mediacodec' | 'h264_videotoolbox' | 'mpeg4' (dự phòng).
  final String encoder;
  final ParticleLayer? particles;

  /// PNG nhỏ chữ "TuKA" (bản miễn phí), đặt ở góc dưới phải.
  final String? watermarkPath;
  final String? musicPath;
  final int fps;
  final String bitrate;

  SlideshowSpec copyWith({String? encoder}) => SlideshowSpec(
        scenes: scenes,
        transitions: transitions,
        transitionSeconds: transitionSeconds,
        outputPath: outputPath,
        width: width,
        height: height,
        encoder: encoder ?? this.encoder,
        particles: particles,
        watermarkPath: watermarkPath,
        musicPath: musicPath,
        fps: fps,
        bitrate: bitrate,
      );

  /// Số khung hình của từng cảnh (làm tròn).
  List<int> get sceneFrames => [for (final s in scenes) (s.seconds * fps).round()];

  /// Số khung hình chuyển cảnh, không quá nửa cảnh ngắn nhất.
  int get transitionFrames {
    final t = (transitionSeconds * fps).round();
    final shortest = sceneFrames.fold<int>(1 << 30, (a, b) => b < a ? b : a);
    return t.clamp(1, shortest ~/ 2).toInt();
  }

  String transitionAt(int k) {
    final raw = transitions.isEmpty ? 'fade' : transitions[(k - 1) % transitions.length];
    final name = kTransitionAliases[raw] ?? raw;
    return kSupportedTransitions.contains(name) ? name : 'fade';
  }

  /// Thời điểm bắt đầu chuyển cảnh thứ k (k = 1..M-1), giây.
  List<double> get transitionOffsets {
    final frames = sceneFrames;
    final t = transitionFrames;
    final out = <double>[];
    var end = frames.first;
    for (var k = 1; k < frames.length; k++) {
      final offset = end - t;
      out.add(offset / fps);
      end = offset + frames[k];
    }
    return out;
  }

  double get totalSeconds {
    final frames = sceneFrames;
    final sum = frames.fold<int>(0, (a, b) => a + b);
    return (sum - (frames.length - 1) * transitionFrames) / fps;
  }
}

abstract final class FfmpegCommandBuilder {
  static String _f(double v) => v.toStringAsFixed(3);

  /// Trả về danh sách tham số (không gồm chữ "ffmpeg").
  static List<String> build(SlideshowSpec s) {
    assert(s.scenes.length >= 2, 'Cần ít nhất 2 cảnh');
    final m = s.scenes.length;
    final args = <String>['-y', '-hide_banner'];

    // ---- Đầu vào -----------------------------------------------------------
    // Mỗi cảnh là 1 khung hình; zoompan sẽ nhân ra đủ số khung.
    for (final sc in s.scenes) {
      if (sc.rawWidth != null && sc.rawHeight != null) {
        args.addAll(['-f', 'rawvideo', '-pix_fmt', 'rgba', '-video_size', '${sc.rawWidth}x${sc.rawHeight}']);
      }
      args.addAll(['-i', sc.path]);
    }
    var nextInput = m;
    int? particleIdx;
    int? markIdx;
    int? musicIdx;
    if (s.particles != null) {
      args.addAll(['-i', s.particles!.path]);
      particleIdx = nextInput++;
    }
    if (s.watermarkPath != null) {
      args.addAll(['-i', s.watermarkPath!]);
      markIdx = nextInput++;
    }
    if (s.musicPath != null) {
      args.addAll(['-stream_loop', '-1', '-i', s.musicPath!]);
      musicIdx = nextInput++;
    }

    // ---- filter_complex ----------------------------------------------------
    final f = StringBuffer();
    final frames = s.sceneFrames;
    // 1) Chuyển động từng cảnh.
    for (var i = 0; i < m; i++) {
      f.write('[$i:v]format=yuv420p,${_zoompan(s.scenes[i].motion, frames[i], s)},'
          'setsar=1,format=yuv420p[v$i];');
    }
    // 2) Nối bằng xfade, mỗi chỗ nối một kiểu.
    final offsets = s.transitionOffsets;
    final t = s.transitionFrames / s.fps;
    var last = 'v0';
    for (var k = 1; k < m; k++) {
      final out = 'x$k';
      f.write('[$last][v$k]xfade=transition=${s.transitionAt(k)}:'
          'duration=${_f(t)}:offset=${_f(offsets[k - 1])}[$out];');
      last = out;
    }
    // 3) Lớp hạt cuộn liên tục (dải ảnh tuần hoàn, lặp vô hạn, cắt theo video).
    final p = s.particles;
    if (particleIdx != null && p != null) {
      final v = _f(p.speed);
      final y = p.rises ? "'-mod(t*$v,${p.period})'" : "'mod(t*$v,${p.period})-${p.period}'";
      final x = p.sway > 0 ? "'${_f(p.sway)}*sin(t*1.3)'" : '0';
      f.write('[$particleIdx:v]format=rgba,loop=loop=-1:size=1:start=0,'
          'setpts=N/${s.fps}/TB[pt];'
          '[$last][pt]overlay=x=$x:y=$y:shortest=1[vp];');
      last = 'vp';
    }
    // 4) Watermark bản miễn phí.
    if (markIdx != null) {
      f.write('[$last][$markIdx:v]overlay=W-w-24:H-h-30[vw];');
      last = 'vw';
    }
    f.write('[$last]format=yuv420p[vout]');

    args.addAll(['-filter_complex', f.toString(), '-map', '[vout]']);

    // ---- Âm thanh ----------------------------------------------------------
    final total = s.totalSeconds;
    if (musicIdx != null) {
      final fadeStart = (total - 2).clamp(0, total);
      args.addAll([
        '-map',
        '$musicIdx:a',
        '-af',
        'afade=t=in:st=0:d=1,afade=t=out:st=${_f(fadeStart.toDouble())}:d=2',
        '-c:a',
        'aac',
        '-b:a',
        '160k',
      ]);
    }

    // ---- Mã hóa đầu ra -----------------------------------------------------
    args.addAll([
      '-c:v',
      s.encoder,
      if (s.encoder == 'libx264') ...['-preset', 'veryfast'],
      '-pix_fmt',
      'yuv420p',
      '-b:v',
      s.bitrate,
      '-r',
      '${s.fps}',
      '-t',
      _f(total),
      '-movflags',
      '+faststart',
      s.outputPath,
    ]);
    return args;
  }

  /// zoompan cho một cảnh: [frames] khung, đầu ra đúng kích thước video.
  /// `on` = số thứ tự khung (0..frames-1); p = on/(frames-1) chạy 0 -> 1.
  static String _zoompan(SceneMotion motion, int frames, SlideshowSpec s) {
    final n = frames <= 1 ? 1 : frames - 1;
    final p = 'on/$n';
    const cx = "x='iw/2-(iw/zoom/2)'";
    const cy = "y='ih/2-(ih/zoom/2)'";
    final (z, x, y) = switch (motion) {
      SceneMotion.zoomIn => ("z='1+0.14*$p'", cx, cy),
      SceneMotion.zoomOut => ("z='1.14-0.14*$p'", cx, cy),
      SceneMotion.gentleIn => ("z='1+0.05*$p'", cx, cy),
      SceneMotion.panRight => ("z='1.12'", "x='(iw-iw/zoom)*$p'", cy),
      SceneMotion.panLeft => ("z='1.12'", "x='(iw-iw/zoom)*(1-$p)'", cy),
      SceneMotion.still => ("z='1'", "x='0'", "y='0'"),
    };
    return 'zoompan=$z:$x:$y:d=$frames:s=${s.width}x${s.height}:fps=${s.fps}';
  }

  /// Chuỗi lệnh đầy đủ để in log / copy chạy thử trên máy tính.
  static String debugString(SlideshowSpec s) => 'ffmpeg ${build(s).map((a) {
        return a.contains(' ') || a.contains(';') || a.contains("'")
            ? '"$a"'
            : a;
      }).join(' ')}';
}
