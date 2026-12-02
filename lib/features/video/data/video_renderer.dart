// ============================================================================
// VideoRenderer – dựng video NGAY TRÊN MÁY
// ----------------------------------------------------------------------------
// Interface tách khỏi thư viện cụ thể. Hôm nay dùng FFmpeg (bản fork cộng
// đồng của FFmpegKit). Khi chuyển sang Media3 (Android) / AVFoundation (iOS),
// chỉ cần viết class mới implement VideoRenderer, không sửa màn hình nào.
//
// Debug:
//   - Câu lệnh FFmpeg đầy đủ được log ở mức debug (copy chạy thử trên máy tính).
//   - Log của FFmpeg được gom lại; lỗi thì 40 dòng cuối được đính kèm log lỗi.
//   - Thời gian dựng được log để so sánh giữa các dòng máy.
// ============================================================================

import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import 'ffmpeg_command_builder.dart';

/// Tiến độ 0..1 và kết quả cuối.
typedef ProgressCallback = void Function(double progress);

abstract interface class VideoRenderer {
  /// Dựng video theo [spec], trả về file mp4. Ném [AppException] khi lỗi.
  Future<File> render(SlideshowSpec spec, {ProgressCallback? onProgress});

  /// Hủy lần dựng đang chạy (nút "Hủy").
  Future<void> cancel();
}

class FfmpegVideoRenderer implements VideoRenderer {
  final _log = AppLogger.tag('FFmpeg');
  int? _sessionId;

  @override
  Future<File> render(SlideshowSpec spec, {ProgressCallback? onProgress}) async {
    final args = FfmpegCommandBuilder.build(spec);
    _log.d(FfmpegCommandBuilder.debugString(spec));

    final totalMs = spec.totalSeconds * 1000;
    final logs = <String>[];
    final done = Completer<File>();
    final sw = Stopwatch()..start();

    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (session) async {
        final code = await session.getReturnCode();
        _log.i('Kết thúc sau ${sw.elapsed.inMilliseconds}ms, code=$code');
        if (ReturnCode.isSuccess(code)) {
          done.complete(File(spec.outputPath));
        } else if (ReturnCode.isCancel(code)) {
          done.completeError(const AppException('render_cancel', 'Đã hủy dựng video.'));
        } else {
          final tail = logs.length > 40 ? logs.sublist(logs.length - 40) : logs;
          _log.e('FFmpeg lỗi:\n${tail.join()}');
          done.completeError(
            AppException(
              ErrorCodes.renderFailed,
              'Không dựng được video trên máy này. Thử giảm số ảnh nhé.',
              cause: 'ffmpeg return code $code',
            ),
          );
        }
      },
      (log) => logs.add(log.getMessage()),
      (stats) {
        if (totalMs <= 0) return;
        final p = (stats.getTime() / totalMs).clamp(0.0, 1.0);
        onProgress?.call(p.toDouble());
      },
    );
    _sessionId = session.getSessionId();
    return done.future;
  }

  @override
  Future<void> cancel() async {
    final id = _sessionId;
    if (id == null) return;
    _log.w('Hủy phiên FFmpeg $id');
    await FFmpegKit.cancel(id);
  }
}

/// Bộ mã hóa phần cứng theo nền tảng (xem FfmpegCommandBuilder).
String platformEncoder() => Platform.isIOS ? 'h264_videotoolbox' : 'h264_mediacodec';

final videoRendererProvider = Provider<VideoRenderer>(
  (ref) => FfmpegVideoRenderer(),
  name: 'videoRendererProvider',
);
