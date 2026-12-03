// ============================================================================
// VideoDraft – trạng thái video đang làm, đi xuyên các màn
// ----------------------------------------------------------------------------
// Chi tiết mẫu -> Chọn ảnh -> Chữ và nhạc -> Đang dựng -> Xem trước -> Chia sẻ
// Mỗi màn đọc/ghi vào đây thay vì truyền tham số qua route.
// Thứ tự trong [photos] = thứ tự xuất hiện trong video (số trên ảnh ở màn 2).
// ============================================================================

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../core/logging/app_logger.dart';
import '../domain/video_models.dart';

@immutable
class VideoDraft {
  const VideoDraft({
    this.template,
    this.photos = const [],
    this.message = '',
    this.music = const NoMusic(),
    this.output,
    this.unlockedHd = false,
    this.musicTouched = false,
  });

  final VideoTemplate? template;
  final List<AssetEntity> photos;
  final String message;
  final MusicChoice music;

  /// File mp4 sau khi dựng xong.
  final File? output;

  /// Đã mở bản HD không watermark (bằng VIP hoặc xem quảng cáo).
  final bool unlockedHd;

  /// Đã chọn nhạc (người dùng tự chọn, hoặc đã gán nhạc mặc định của mẫu).
  /// Dùng để chỉ gán `defaultMusicId` một lần, không ghi đè lựa chọn của người dùng.
  final bool musicTouched;

  bool get hasEnoughPhotos => template != null && photos.length >= template!.minPhotos;

  VideoDraft copyWith({
    VideoTemplate? template,
    List<AssetEntity>? photos,
    String? message,
    MusicChoice? music,
    File? output,
    bool? unlockedHd,
    bool? musicTouched,
  }) =>
      VideoDraft(
        template: template ?? this.template,
        photos: photos ?? this.photos,
        message: message ?? this.message,
        music: music ?? this.music,
        output: output ?? this.output,
        unlockedHd: unlockedHd ?? this.unlockedHd,
        musicTouched: musicTouched ?? this.musicTouched,
      );

  @override
  String toString() => 'VideoDraft(template=${template?.id}, '
      'photos=${photos.length}, music=${music.runtimeType}, '
      'output=${output?.path}, hd=$unlockedHd)';
}

class VideoDraftController extends Notifier<VideoDraft> {
  final _log = AppLogger.tag('VideoDraft');

  @override
  VideoDraft build() => const VideoDraft();

  void start(VideoTemplate t) {
    _log.i('Bắt đầu video với mẫu ${t.id}');
    state = VideoDraft(
      template: t,
      message: t.suggestedMessages.isNotEmpty ? t.suggestedMessages.first : '',
    );
  }

  void setPhotos(List<AssetEntity> photos) => state = state.copyWith(photos: photos);

  /// Chạm ảnh: chưa chọn -> thêm vào cuối; đã chọn -> bỏ (thứ tự dồn lại).
  void togglePhoto(AssetEntity a) {
    final list = [...state.photos];
    final idx = list.indexWhere((p) => p.id == a.id);
    if (idx >= 0) {
      list.removeAt(idx);
    } else if (list.length < (state.template?.maxPhotos ?? 16)) {
      list.add(a);
    } else {
      _log.d('Đã đủ số ảnh tối đa');
      return;
    }
    state = state.copyWith(photos: list);
  }

  void setMessage(String m) => state = state.copyWith(message: m);
  void setMusic(MusicChoice m) => state = state.copyWith(music: m, musicTouched: true);

  /// Gán nhạc nền đi kèm mẫu (`defaultMusicId`) nếu người dùng chưa chọn gì.
  void applyDefaultMusic(List<MusicTrack> tracks) {
    if (state.musicTouched) return;
    final id = state.template?.defaultMusicId;
    final track = id == null ? null : tracks.where((t) => t.id == id).firstOrNull;
    if (track != null) _log.i('Nhạc mặc định của mẫu: ${track.id}');
    state = state.copyWith(
      music: track == null ? null : LicensedMusic(track),
      musicTouched: true,
    );
  }

  void setOutput(File f) => state = state.copyWith(output: f);
  void unlockHd() {
    _log.i('Mở khóa bản HD');
    state = state.copyWith(unlockedHd: true);
  }

  void reset() => state = const VideoDraft();
}

final videoDraftProvider = NotifierProvider<VideoDraftController, VideoDraft>(
  VideoDraftController.new,
  name: 'videoDraftProvider',
);
