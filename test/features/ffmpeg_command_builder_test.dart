// Câu lệnh FFmpeg v2: thời lượng theo khung hình, offset xfade, chuyển động
// từng cảnh, lớp hạt, watermark, nhạc, encoder dự phòng.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/video/data/ffmpeg_command_builder.dart';
import 'package:tuka/features/video/data/video_renderer.dart';
import 'package:tuka/features/video/domain/video_style.dart';
import 'package:tuka/features/video/domain/video_timing.dart';

void main() {
  const spec = SlideshowSpec(
    scenes: [
      SceneInput(path: 'intro.png', seconds: 2.6),
      SceneInput(path: 'a.png', seconds: 3, motion: SceneMotion.zoomIn),
      SceneInput(path: 'b.png', seconds: 3, motion: SceneMotion.panLeft),
      SceneInput(path: 'outro.png', seconds: 3.4),
    ],
    transitions: ['circleopen', 'khong-ton-tai'],
    transitionSeconds: 0.6,
    outputPath: 'out.mp4',
    width: 720,
    height: 1280,
    encoder: 'h264_mediacodec',
    particles: ParticleLayer(path: 'parts.png', rises: true, speed: 35, sway: 6),
    watermarkPath: 'wm.png',
    musicPath: 'music.m4a',
  );

  String filter(SlideshowSpec s) {
    final args = FfmpegCommandBuilder.build(s);
    return args[args.indexOf('-filter_complex') + 1];
  }

  test('tổng thời lượng = tổng các cảnh - (M-1)*t', () {
    // 2.6 + 3 + 3 + 3.4 - 3*0.6 = 10.2
    expect(spec.totalSeconds, closeTo(10.2, 1e-9));
    expect(spec.sceneFrames, [78, 90, 90, 102]);
  });

  test('offset xfade = kết thúc chuỗi trước - t, mỗi chỗ nối một kiểu', () {
    expect(spec.transitionOffsets, [closeTo(2.0, 1e-9), closeTo(4.4, 1e-9), closeTo(6.8, 1e-9)]);
    final fc = filter(spec);
    expect(fc, contains('xfade=transition=circleopen:duration=0.600:offset=2.000'));
    // kiểu không hỗ trợ -> fade
    expect(fc, contains('xfade=transition=fade:duration=0.600:offset=4.400'));
    expect(fc, contains('xfade=transition=circleopen:duration=0.600:offset=6.800'));
  });

  test('slideup (làm FFmpeg 8.0 crash) được thay bằng smoothup', () {
    const s = SlideshowSpec(
      scenes: [
        SceneInput(path: 'a.png', seconds: 3),
        SceneInput(path: 'b.png', seconds: 3),
        SceneInput(path: 'c.png', seconds: 3),
      ],
      transitions: ['slideup', 'slidedown'],
      transitionSeconds: 0.5,
      outputPath: 'o.mp4',
      width: 720,
      height: 1280,
      encoder: 'mpeg4',
    );
    expect(s.transitionAt(1), 'smoothup');
    expect(s.transitionAt(2), 'smoothdown');
    expect(filter(s), isNot(contains('slideup')));
  });

  test('mỗi cảnh có zoompan đúng số khung và chuyển động', () {
    final fc = filter(spec);
    expect(fc, contains("[1:v]format=yuv420p,zoompan=z='1+0.14*on/89'"));
    expect(fc, contains("x='(iw-iw/zoom)*(1-on/89)'"));
    expect(fc, contains('d=102:s=720x1280:fps=30'));
  });

  test('lớp hạt bay lên cuộn tuần hoàn, watermark ở góc dưới phải', () {
    final fc = filter(spec);
    expect(fc, contains('loop=loop=-1:size=1:start=0,setpts=N/30/TB[pt]'));
    expect(fc, contains("y='-mod(t*35.000,1280)'"));
    expect(fc, contains('overlay=W-w-24:H-h-30'));
    expect(fc, endsWith('[vw]format=yuv420p[vout]'));
  });

  test('có nhạc thì lặp nhạc, hiện dần và tắt dần cuối', () {
    final args = FfmpegCommandBuilder.build(spec);
    expect(args, containsAllInOrder(['-stream_loop', '-1', '-i', 'music.m4a']));
    expect(args, containsAllInOrder(['-map', '[vout]', '-map', '6:a']));
    expect(args.join(' '), contains('afade=t=in:st=0:d=1,afade=t=out:st=8.200:d=2'));
    expect(args, containsAllInOrder(['-t', '10.200']));
    expect(args.last, 'out.mp4');
  });

  test('ảnh RGBA thô khai báo kích thước trước -i', () {
    const raw = SlideshowSpec(
      scenes: [
        SceneInput(path: 'a.rgba', seconds: 3, rawWidth: 1080, rawHeight: 1920),
        SceneInput(path: 'b.rgba', seconds: 3, rawWidth: 1080, rawHeight: 1920),
      ],
      transitions: [],
      transitionSeconds: 0.5,
      outputPath: 'o.mp4',
      width: 720,
      height: 1280,
      encoder: 'mpeg4',
    );
    final args = FfmpegCommandBuilder.build(raw);
    expect(
      args,
      containsAllInOrder(['-f', 'rawvideo', '-pix_fmt', 'rgba', '-video_size', '1080x1920', '-i', 'a.rgba']),
    );
    expect(args, isNot(contains('-preset')));
    expect(filter(raw), endsWith('[x1]format=yuv420p[vout]'));
  });

  test('thời lượng khớp VideoTiming', () {
    final timing = VideoTiming.of(photos: 8, templateSecondsPerPhoto: 4, transitionSeconds: 0.6);
    final s = SlideshowSpec(
      scenes: [for (final sec in timing.sceneSeconds) SceneInput(path: 'x', seconds: sec)],
      transitions: const ['fade'],
      transitionSeconds: timing.transitionSeconds,
      outputPath: 'o.mp4',
      width: 720,
      height: 1280,
      encoder: 'mpeg4',
    );
    expect(s.totalSeconds, closeTo(timing.totalSeconds, 8 / 30));
  });

  test('photoMotion theo phong cách mẫu', () {
    expect(photoMotion(MotionStyle.kenBurns, 0), SceneMotion.zoomIn);
    expect(photoMotion(MotionStyle.kenBurns, 1), SceneMotion.zoomOut);
    expect(photoMotion(MotionStyle.pan, 3), SceneMotion.panLeft);
    expect(photoMotion(MotionStyle.still, 2), SceneMotion.still);
  });

  test('fallbackEncodersFor: encoder phần cứng rồi mpeg4, không trùng lặp', () {
    expect(fallbackEncodersFor('h264_mediacodec'), ['h264_mediacodec', 'mpeg4']);
    expect(fallbackEncodersFor('mpeg4'), ['mpeg4']);
  });
}
