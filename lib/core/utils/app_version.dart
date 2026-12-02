// ============================================================================
// AppVersion – so sánh phiên bản dạng MAJOR.MINOR.PATCH
// ----------------------------------------------------------------------------
// Dùng cho: bắt buộc cập nhật (UpdateGate) và lọc nội dung theo
// `minAppVersion`. So sánh TỪNG SỐ, không so chuỗi:
//   "1.10.0" > "1.9.0"   (so chuỗi sẽ sai)
//   "1.2"    == "1.2.0"  (thiếu phần coi như 0)
//   "1.2.0+15" -> bỏ phần build number sau dấu "+"
// Chuỗi không hợp lệ được coi là 0.0.0 và có log cảnh báo.
// ============================================================================

import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';

@immutable
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  /// Phân tích chuỗi phiên bản. Không bao giờ ném lỗi.
  factory AppVersion.parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return zero;
    final core = raw.trim().split('+').first.split('-').first;
    final parts = core.split('.');
    int at(int i) => i < parts.length ? int.tryParse(parts[i]) ?? -1 : 0;
    final values = [at(0), at(1), at(2)];
    if (values.any((v) => v < 0)) {
      _log.w('Phiên bản không hợp lệ: "$raw", coi như 0.0.0');
      return zero;
    }
    return AppVersion(values[0], values[1], values[2]);
  }

  static const zero = AppVersion(0, 0, 0);
  static final _log = AppLogger.tag('AppVersion');

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator <(AppVersion other) => compareTo(other) < 0;
  bool operator <=(AppVersion other) => compareTo(other) <= 0;
  bool operator >(AppVersion other) => compareTo(other) > 0;
  bool operator >=(AppVersion other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
