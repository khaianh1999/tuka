// ============================================================================
// VideoTiming – thời lượng từng cảnh của video (thuần Dart, có unit test)
// ----------------------------------------------------------------------------
// Cấu trúc: [mở đầu] -> ảnh 1 -> ... -> ảnh N -> [kết thúc], giữa mỗi cặp cảnh
// là một chuyển cảnh xfade dài t giây (hai cảnh chồng lên nhau t giây).
//
//   tổng = intro + N*d + outro - (N+1)*t
//
// d (giây mỗi ảnh) lấy theo mẫu (`secondsPerPhoto`) nhưng tự rút ngắn để tổng
// không vượt [maxSeconds] (VIDEO_MAX_SECONDS, mặc định 45 giây), và không ngắn
// hơn [minPhotoSeconds] để người xem kịp nhìn ảnh.
// ============================================================================

import 'package:flutter/foundation.dart';

@immutable
class VideoTiming {
  const VideoTiming._({
    required this.photos,
    required this.photoSeconds,
    required this.transitionSeconds,
  });

  factory VideoTiming.of({
    required int photos,
    required double templateSecondsPerPhoto,
    required double transitionSeconds,
    int maxSeconds = 45,
  }) {
    final n = photos < 1 ? 1 : photos;
    final t = transitionSeconds.clamp(0.2, 1.2).toDouble();
    final fit = (maxSeconds - introSeconds - outroSeconds + (n + 1) * t) / n;
    final upper = templateSecondsPerPhoto < minPhotoSeconds ? minPhotoSeconds : templateSecondsPerPhoto;
    final d = fit.clamp(minPhotoSeconds, upper).toDouble();
    return VideoTiming._(photos: n, photoSeconds: _round(d), transitionSeconds: t);
  }

  static const introSeconds = 2.6;
  static const outroSeconds = 3.4;
  static const minPhotoSeconds = 2.2;

  final int photos;
  final double photoSeconds;
  final double transitionSeconds;

  /// Thời lượng từng cảnh theo thứ tự: mở đầu, N ảnh, kết thúc.
  List<double> get sceneSeconds => [
        introSeconds,
        for (var i = 0; i < photos; i++) photoSeconds,
        outroSeconds,
      ];

  double get totalSeconds => introSeconds + photos * photoSeconds + outroSeconds - (photos + 1) * transitionSeconds;

  Duration get total => Duration(milliseconds: (totalSeconds * 1000).round());

  /// Thời điểm bắt đầu chuyển cảnh thứ k (k = 1..số cảnh-1) tính từ đầu video.
  List<double> get transitionOffsets {
    final out = <double>[];
    var end = sceneSeconds.first;
    for (var k = 1; k < sceneSeconds.length; k++) {
      final offset = end - transitionSeconds;
      out.add(offset);
      end = offset + sceneSeconds[k];
    }
    return out;
  }

  static double _round(double v) => (v * 1000).round() / 1000;
}
