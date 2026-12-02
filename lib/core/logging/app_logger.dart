// ============================================================================
// AppLogger – log tập trung cho toàn app
// ----------------------------------------------------------------------------
// Cách dùng trong mỗi tính năng:
//
//   final _log = AppLogger.tag('UpdateGate');
//   _log.i('Phiên bản hiện tại 1.1.0, tối thiểu 1.2.0 -> chặn');
//   _log.e('Không mở được Store', error, stackTrace);
//
// Hành vi:
//   - Debug/dev: in ra console (dart:developer) có tag, thời gian, màu theo mức.
//   - Release: chỉ warning/error được gửi lên Crashlytics (log + non-fatal).
//   - Luôn giữ 300 dòng gần nhất trong bộ nhớ để xem ở Debug Panel.
//
// Không dùng print() ở bất kỳ đâu (lint avoid_print đã bật).
// ============================================================================

import 'dart:collection';
import 'dart:developer' as developer;

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Mức log, xếp từ chi tiết nhất đến nghiêm trọng nhất.
enum LogLevel {
  verbose,
  debug,
  info,
  warning,
  error;

  /// Đọc từ chuỗi trong file config, sai giá trị thì về [debug].
  static LogLevel parse(String raw) => LogLevel.values.firstWhere(
        (l) => l.name == raw.trim().toLowerCase(),
        orElse: () => LogLevel.debug,
      );

  String get short => switch (this) {
        LogLevel.verbose => 'V',
        LogLevel.debug => 'D',
        LogLevel.info => 'I',
        LogLevel.warning => 'W',
        LogLevel.error => 'E',
      };
}

/// Một dòng log, lưu lại để hiện trong Debug Panel.
@immutable
class LogRecord {
  const LogRecord({
    required this.time,
    required this.level,
    required this.tag,
    required this.message,
    this.error,
  });

  final DateTime time;
  final LogLevel level;
  final String tag;
  final String message;
  final Object? error;

  @override
  String toString() {
    final t = time.toIso8601String().substring(11, 23);
    final err = error == null ? '' : ' | $error';
    return '$t ${level.short}/$tag: $message$err';
  }
}

/// Logger có gắn tag (tên tính năng). Tạo bằng [AppLogger.tag].
class AppLogger {
  AppLogger._(this._tag);

  /// Tạo logger cho một tính năng, vd `AppLogger.tag('GiftRepo')`.
  factory AppLogger.tag(String tag) => AppLogger._(tag);

  final String _tag;

  // ---- Cấu hình toàn cục (gọi một lần trong bootstrap) ---------------------
  static LogLevel _minLevel = LogLevel.debug;
  static bool _crashlyticsEnabled = false;
  static const int _bufferSize = 300;
  static final ListQueue<LogRecord> _buffer = ListQueue<LogRecord>();

  /// Thiết lập mức log tối thiểu và có gửi Crashlytics hay không.
  static void configure({
    required LogLevel minLevel,
    required bool sendToCrashlytics,
  }) {
    _minLevel = minLevel;
    _crashlyticsEnabled = sendToCrashlytics;
  }

  /// Bản sao các dòng log gần nhất (mới nhất ở cuối) cho Debug Panel.
  static List<LogRecord> get recent => List.unmodifiable(_buffer);

  static void clearRecent() => _buffer.clear();

  // ---- API ghi log ---------------------------------------------------------
  void v(String message) => _log(LogLevel.verbose, message);
  void d(String message) => _log(LogLevel.debug, message);
  void i(String message) => _log(LogLevel.info, message);
  void w(String message, [Object? error, StackTrace? stack]) =>
      _log(LogLevel.warning, message, error, stack);
  void e(String message, [Object? error, StackTrace? stack]) =>
      _log(LogLevel.error, message, error, stack);

  void _log(
    LogLevel level,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    if (level.index < _minLevel.index) return;

    final record = LogRecord(
      time: DateTime.now(),
      level: level,
      tag: _tag,
      message: message,
      error: error,
    );
    _buffer.addLast(record);
    if (_buffer.length > _bufferSize) _buffer.removeFirst();

    // 1) Console (debug/profile hoặc khi bật log chi tiết).
    if (!kReleaseMode || level.index >= LogLevel.warning.index) {
      developer.log(
        '${level.short}: $message',
        name: 'TuKA/$_tag',
        level: _developerLevel(level),
        error: error,
        stackTrace: stack,
      );
    }

    // 2) Crashlytics (release): warning -> breadcrumb, error -> non-fatal.
    if (_crashlyticsEnabled && level.index >= LogLevel.warning.index) {
      final crash = FirebaseCrashlytics.instance;
      crash.log(record.toString());
      if (level == LogLevel.error && error != null) {
        crash.recordError(error, stack, reason: '$_tag: $message');
      }
    }
  }

  /// Ánh xạ sang mức của dart:developer để DevTools lọc được.
  static int _developerLevel(LogLevel level) => switch (level) {
        LogLevel.verbose => 300,
        LogLevel.debug => 500,
        LogLevel.info => 800,
        LogLevel.warning => 900,
        LogLevel.error => 1000,
      };
}
