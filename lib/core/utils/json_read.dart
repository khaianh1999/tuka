// ============================================================================
// JsonRead – đọc an toàn dữ liệu Map từ Firestore
// ----------------------------------------------------------------------------
// Firestore trả về Map<String, dynamic>, admin có thể nhập sai kiểu (số thành
// chuỗi, thiếu trường...). Mọi model đọc qua các hàm này để:
//   - Không crash vì sai kiểu: trả giá trị mặc định + log cảnh báo.
//   - Chấp nhận thời gian dạng Timestamp, chuỗi ISO hoặc số mili-giây.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';

import '../logging/app_logger.dart';

final _log = AppLogger.tag('JsonRead');

extension JsonRead on Map<String, dynamic> {
  String str(String key, [String fallback = '']) {
    final v = this[key];
    if (v == null) return fallback;
    return v is String ? v : v.toString();
  }

  String? strOrNull(String key) {
    final v = this[key];
    if (v == null) return null;
    final s = v is String ? v : v.toString();
    return s.isEmpty ? null : s;
  }

  bool boolean(String key, {bool fallback = false}) {
    final v = this[key];
    if (v is bool) return v;
    if (v is String) return v.toLowerCase() == 'true';
    if (v is num) return v != 0;
    return fallback;
  }

  int integer(String key, [int fallback = 0]) {
    final v = this[key];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  double number(String key, [double fallback = 0]) {
    final v = this[key];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  List<String> strings(String key) {
    final v = this[key];
    if (v is List) return v.map((e) => e.toString()).toList();
    return const [];
  }

  /// Map con (tên `obj` để không trùng với Map.map có sẵn).
  Map<String, dynamic> obj(String key) {
    final v = this[key];
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
    return const {};
  }

  List<Map<String, dynamic>> objs(String key) {
    final v = this[key];
    if (v is! List) return const [];
    return v
        .whereType<Map<Object?, Object?>>()
        .map((m) => m.map((k, val) => MapEntry(k.toString(), val)))
        .toList();
  }

  /// Thời gian: Timestamp | "2027-01-08" | "2027-01-08T00:00:00+07:00" | ms.
  DateTime? time(String key) {
    final v = this[key];
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) {
      final t = DateTime.tryParse(v);
      if (t == null) _log.w('Sai định dạng thời gian ở "$key": $v');
      return t;
    }
    _log.w('Kiểu thời gian không hỗ trợ ở "$key": ${v.runtimeType}');
    return null;
  }
}
