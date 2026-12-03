// ============================================================================
// Model của tính năng VIDEO KỶ NIỆM
// ----------------------------------------------------------------------------
// VideoTemplate (collection `videoTemplates`):
// {
//   "enabled": true, "priority": 10, "occasion": "tet-2027",
//   "name": "Đào nở", "description": "...",
//   "previewImage": "videoTemplates/dao-no/preview.webp",
//   "isPremium": false, "minPhotos": 8, "maxPhotos": 16,
//   "isFeatured": true,               // thẻ lớn "Nổi bật tuần này" ở tab Mẫu
//   "defaultPhotos": 12,              // số ảnh hiện trên thẻ: "12 ảnh · 0:45"
//   "secondsPerPhoto": 2.5, "transitionSeconds": 0.6,
//   "transition": "fade",             // tên hiệu ứng xfade của FFmpeg
//   "frameImage": "videoTemplates/dao-no/frame.png",   // khung trang trí (tùy chọn)
//   "defaultMusicId": "xuan-sum-vay",
//   "suggestedMessages": ["2026 của nhà mình", "Năm mới bình an"],
//   "style": { "layout": "polaroid", "particles": "peach", ... }  // xem VideoStyle
// }
// Video = cảnh mở đầu + N ảnh + cảnh kết, tổng tối đa 45 giây (VideoTiming).
//
// MusicTrack (collection `musicTracks`):
// { "enabled": true, "name": "Xuân sum vầy", "artist": "...",
//   "file": "music/xuan-sum-vay.m4a", "seconds": 45,
//   "license": "Mua đứt - HĐ số ..." }
// ============================================================================

import 'package:flutter/foundation.dart';

import '../../../core/utils/json_read.dart';
import '../../content/domain/content_meta.dart';
import 'video_style.dart';
import 'video_timing.dart';

@immutable
class VideoTemplate implements HasContentMeta {
  const VideoTemplate({
    required this.meta,
    required this.name,
    required this.description,
    required this.previewImage,
    required this.isPremium,
    this.isFeatured = false,
    required this.minPhotos,
    required this.maxPhotos,
    required this.defaultPhotos,
    required this.secondsPerPhoto,
    required this.transitionSeconds,
    required this.transition,
    this.frameImage,
    this.defaultMusicId,
    this.suggestedMessages = const [],
    this.style = const VideoStyle(),
  });

  factory VideoTemplate.fromDoc(String id, Map<String, dynamic> m) =>
      VideoTemplate(
        meta: ContentMeta.fromMap(id, m),
        name: m.str('name', id),
        description: m.str('description'),
        previewImage: m.str('previewImage'),
        isPremium: m.boolean('isPremium'),
        isFeatured: m.boolean('isFeatured'),
        minPhotos: m.integer('minPhotos', 6),
        maxPhotos: m.integer('maxPhotos', 16),
        defaultPhotos: m.integer('defaultPhotos', 0),
        secondsPerPhoto: m.number('secondsPerPhoto', 2.5),
        transitionSeconds: m.number('transitionSeconds', 0.6),
        transition: m.str('transition', 'fade'),
        frameImage: m.strOrNull('frameImage'),
        defaultMusicId: m.strOrNull('defaultMusicId'),
        suggestedMessages: m.strings('suggestedMessages'),
        style: VideoStyle.resolve(
          templateId: id,
          occasion: m.strOrNull('occasion'),
          data: m['style'] is Map ? Map<String, dynamic>.from(m['style'] as Map) : null,
        ),
      );

  @override
  final ContentMeta meta;
  final String name;
  final String description;
  final String previewImage;
  final bool isPremium;
  final bool isFeatured;
  final int minPhotos;
  final int maxPhotos;

  /// Số ảnh tiêu biểu để hiển thị; 0 = lấy giữa min và max.
  final int defaultPhotos;
  final double secondsPerPhoto;
  final double transitionSeconds;
  final String transition;
  final String? frameImage;
  final String? defaultMusicId;
  final List<String> suggestedMessages;

  /// Bố cục, chuyển động, hiệu ứng... làm mỗi mẫu ra video khác nhau.
  final VideoStyle style;

  String get id => meta.id;

  /// Số ảnh dùng cho nhãn thẻ, luôn nằm trong [minPhotos, maxPhotos].
  int get typicalPhotos => (defaultPhotos > 0
          ? defaultPhotos
          : ((minPhotos + maxPhotos) / 2).round())
      .clamp(minPhotos, maxPhotos);

  /// Thời lượng từng cảnh khi dựng với [photos] ảnh (xem VideoTiming).
  VideoTiming timingFor(int photos, {int maxSeconds = 45}) => VideoTiming.of(
        photos: photos,
        templateSecondsPerPhoto: secondsPerPhoto,
        transitionSeconds: transitionSeconds,
        maxSeconds: maxSeconds,
      );

  /// Thời lượng video với [photos] ảnh, gồm cảnh mở đầu và kết thúc.
  Duration durationFor(int photos) => photos <= 0 ? Duration.zero : timingFor(photos).total;

  /// "12 ảnh · 0:45"
  String get summaryLabel {
    final n = typicalPhotos;
    final total = (durationFor(n).inMilliseconds / 1000).round(); // 39.6s -> 0:40
    final ss = (total % 60).toString().padLeft(2, '0');
    return '$n ảnh · ${total ~/ 60}:$ss';
  }
}

@immutable
class MusicTrack implements HasContentMeta {
  const MusicTrack({
    required this.meta,
    required this.name,
    required this.artist,
    required this.file,
    required this.seconds,
  });

  factory MusicTrack.fromDoc(String id, Map<String, dynamic> m) => MusicTrack(
        meta: ContentMeta.fromMap(id, m),
        name: m.str('name', id),
        artist: m.str('artist'),
        file: m.str('file'),
        seconds: m.integer('seconds'),
      );

  @override
  final ContentMeta meta;
  final String name;
  final String artist;

  /// Đường dẫn trong Firebase Storage.
  final String file;
  final int seconds;

  String get id => meta.id;
}

/// Nguồn nhạc người dùng chọn cho video.
sealed class MusicChoice {
  const MusicChoice();
}

/// Không dùng nhạc (người dùng tự thêm khi đăng TikTok/Facebook).
class NoMusic extends MusicChoice {
  const NoMusic();
}

/// Nhạc có giấy phép của TuKA (tải từ Storage).
class LicensedMusic extends MusicChoice {
  const LicensedMusic(this.track);
  final MusicTrack track;
}

/// File nhạc trong máy người dùng (app không phân phối nhạc này).
class LocalMusic extends MusicChoice {
  const LocalMusic(this.path);
  final String path;
}
