// ============================================================================
// VideoRenderer – dựng video NGAY TRÊN MÁY
// ----------------------------------------------------------------------------
// Interface tách khỏi thư viện cụ thể. Hôm nay dùng FFmpeg (bản fork cộng
// đồng của FFmpegKit). Khi chuyển sang Media3 (Android) / AVFoundation (iOS),
// chỉ cần viết class mới implement VideoRenderer, không sửa màn hình nào.
//
// Dự phòng encoder:
//   Một số thiết bị hoặc máy ảo Android có `h264_mediacodec` trả về code=0
//   nhưng rớt toàn bộ frame (file mp4 chỉ ~262 bytes). Khi phát hiện file < 10KB
//   Có nhạc thì file lỗi vẫn nặng cả MB (chỉ có tiếng) nên còn kiểm tra bằng
//   FFprobe: phải có luồng hình dài ít nhất nửa video.
//   Khi file không hợp lệ hoặc mã trả về != 0, renderer tự thử lại bằng `mpeg4` (bản FFmpeg LGPL
//   `ffmpeg_kit_flutter_new_min` không có libx264 – đó là thư viện GPL).
//
// Debug:
//   - Câu lệnh FFmpeg đầy đủ được log ở mức debug (copy chạy thử trên máy tính).
//   - Log của FFmpeg được gom lại; lỗi thì 20 dòng cuối được đính kèm log lỗi.
//   - Thời gian dựng được log để so sánh giữa các dòng máy.
// ============================================================================

import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import 'ffmpeg_command_builder.dart';

/// Kích thước tối thiểu để coi một file mp4 là hợp lệ (10 KB).
const int minValidVideoBytes = 10 * 1024;

/// Danh sách encoder theo thứ tự ưu tiên, không trùng lặp.
List<String> fallbackEncodersFor(String primary) {
  final result = <String>[];
  for (final e in [primary, 'mpeg4']) {
    if (e.isNotEmpty && !result.contains(e)) result.add(e);
  }
  return result;
}

/// Tiến độ 0..1 và kết quả cuối.
typedef ProgressCallback = void Function(double progress);

abstract interface class VideoRenderer {
  /// Encoder đã tạo ra file thành công ở lần dựng gần nhất.
  String? get lastUsedEncoder;

  /// Dựng video theo [spec], trả về file mp4. Ném [AppException] khi lỗi.
  Future<File> render(SlideshowSpec spec, {ProgressCallback? onProgress});

  /// Hủy lần dựng đang chạy (nút "Hủy").
  Future<void> cancel();
}

class FfmpegVideoRenderer implements VideoRenderer {
  final _log = AppLogger.tag('FFmpeg');
  int? _sessionId;
  String? _lastUsedEncoder;

  @override
  String? get lastUsedEncoder => _lastUsedEncoder;

  @override
  Future<File> render(SlideshowSpec spec, {ProgressCallback? onProgress}) async {
    _lastUsedEncoder = null;
    final encoders = fallbackEncodersFor(spec.encoder);
    Object? lastCause;

    for (final encoder in encoders) {
      final attemptSpec =
          encoder == spec.encoder ? spec : spec.copyWith(encoder: encoder);
      try {
        final out = await _runSingle(attemptSpec, onProgress: onProgress);
        final problem = await _checkOutput(out, attemptSpec.totalSeconds);
        if (problem == null) {
          _lastUsedEncoder = encoder;
          _log.i('Dựng video thành công với $encoder (${(out.lengthSync() / 1024).round()} KB)');
          return out;
        }
        _log.w('Encoder $encoder ra file không hợp lệ ($problem), thử bộ mã hóa dự phòng...');
        lastCause = 'encoder $encoder produced invalid file ($problem)';
        if (out.existsSync()) out.deleteSync();
      } on AppException catch (e) {
        if (e.code == 'render_cancel') rethrow;
        lastCause = e.cause ?? e.userMessage;
        _deletePartial(attemptSpec.outputPath);
      }
    }

    throw AppException(
      ErrorCodes.renderFailed,
      'Không dựng được video trên máy này. Thử giảm số ảnh nhé.',
      cause: lastCause ?? 'all encoders failed',
    );
  }

  Future<File> _runSingle(
    SlideshowSpec spec, {
    ProgressCallback? onProgress,
  }) async {
    final args = FfmpegCommandBuilder.build(spec);
    _log.d('[${spec.encoder}] ${FfmpegCommandBuilder.debugString(spec)}');

    final totalMs = spec.totalSeconds * 1000;
    final logs = <String>[];
    final done = Completer<File>();
    final sw = Stopwatch()..start();

    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (session) async {
        final code = await session.getReturnCode();
        _log.i('[${spec.encoder}] Kết thúc sau ${sw.elapsed.inMilliseconds}ms, code=$code');
        if (ReturnCode.isSuccess(code)) {
          done.complete(File(spec.outputPath));
        } else if (ReturnCode.isCancel(code)) {
          done.completeError(const AppException('render_cancel', 'Đã hủy dựng video.'));
        } else {
          final tail = logs.length > 20 ? logs.sublist(logs.length - 20) : logs;
          _log.e('FFmpeg (${spec.encoder}) lỗi:\n${tail.join()}');
          done.completeError(
            AppException(
              ErrorCodes.renderFailed,
              'Không dựng được video trên máy này. Thử giảm số ảnh nhé.',
              cause: 'ffmpeg (${spec.encoder}) return code $code',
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

  /// null nếu file dùng được; ngược lại là lý do (để log).
  Future<String?> _checkOutput(File out, double expectedSeconds) async {
    final size = out.existsSync() ? out.lengthSync() : 0;
    if (size < minValidVideoBytes) return '$size bytes';
    try {
      final session = await FFprobeKit.getMediaInformation(out.path);
      final info = session.getMediaInformation();
      if (info == null) return 'không đọc được thông tin media';
      final video = info.getStreams().where((s) => s.getType() == 'video').firstOrNull;
      if (video == null) return 'không có luồng hình ($size bytes, chỉ có tiếng)';
      final seconds = double.tryParse('${video.getAllProperties()?['duration'] ?? info.getDuration() ?? ''}');
      if (seconds != null && seconds < expectedSeconds * 0.5) {
        return 'luồng hình chỉ dài ${seconds.toStringAsFixed(1)}s';
      }
      return null;
    } catch (e) {
      // FFprobe lỗi thì không chặn: file đã qua kiểm tra dung lượng.
      _log.w('Không kiểm tra được file bằng FFprobe', e);
      return null;
    }
  }

  void _deletePartial(String path) {
    final f = File(path);
    if (f.existsSync()) {
      try {
        f.deleteSync();
      } catch (_) {}
    }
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
