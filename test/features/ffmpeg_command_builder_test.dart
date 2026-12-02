// Câu lệnh FFmpeg: thời lượng, offset xfade, lớp phủ, nhạc.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/video/data/ffmpeg_command_builder.dart';
import 'package:tuka/features/video/data/video_renderer.dart';

void main() {
  const spec = SlideshowSpec(
    photoPaths: ['a.jpg', 'b.jpg', 'c.jpg'],
    outputPath: 'out.mp4',
    width: 720,
    height: 1280,
    secondsPerPhoto: 2.5,
    transitionSeconds: 0.5,
    transition: 'fade',
    encoder: 'h264_mediacodec',
    textOverlayPath: 'text.png',
    watermarkOverlayPath: 'wm.png',
    musicPath: 'music.m4a',
  );

  test('tổng thời lượng = N*d - (N-1)*t', () {
    expect(spec.totalSeconds, closeTo(6.5, 1e-9));
  });

  test('offset xfade đúng k*(d-t)', () {
    final fc = FfmpegCommandBuilder.build(spec)[
        FfmpegCommandBuilder.build(spec).indexOf('-filter_complex') + 1];
    expect(fc, contains('offset=2.000'));
    expect(fc, contains('offset=4.000'));
    expect(fc, contains("enable='gte(t,4.000)'"));
    expect(fc, contains('[wm]overlay'));
  });

  test('có nhạc thì map audio và fade cuối', () {
    final args = FfmpegCommandBuilder.build(spec);
    expect(args, containsAllInOrder(['-map', '[vout]']));
    expect(args.join(' '), contains('afade=t=out:st=5.000:d=1.5'));
    expect(args.last, 'out.mp4');
  });

  test('libx264 thêm preset veryfast và pix_fmt yuv420p', () {
    final args = FfmpegCommandBuilder.build(spec.copyWith(encoder: 'libx264'));
    expect(
      args,
      containsAllInOrder(['-c:v', 'libx264', '-preset', 'veryfast', '-pix_fmt', 'yuv420p']),
    );
  });

  test('fallbackEncodersFor giữ thứ tự ưu tiên và không trùng lặp', () {
    expect(
      fallbackEncodersFor('h264_mediacodec'),
      ['h264_mediacodec', 'libx264', 'mpeg4'],
    );
    expect(fallbackEncodersFor('libx264'), ['libx264', 'mpeg4']);
  });
}
