// ============================================================================
// ContentFilter – quyết định một mục nội dung có được HIỆN hay không
// ----------------------------------------------------------------------------
// Một mục chỉ hiện khi thỏa TẤT CẢ:
//   1. enabled == true
//   2. now nằm trong [startAt, endAt) (trường nào trống thì bỏ qua)
//   3. platforms rỗng hoặc chứa nền tảng hiện tại
//   4. phiên bản app >= minAppVersion
//   5. audience == all, hoặc audience == testers và đây là bản thử nghiệm
//
// [explain] trả về lý do bị ẩn -> hiện trong Debug Panel để admin biết vì sao
// món quà / mẫu vừa thêm chưa thấy trên máy.
// ============================================================================

import 'package:flutter/foundation.dart';

import '../../../core/utils/app_version.dart';
import 'content_meta.dart';

@immutable
class ContentFilter {
  const ContentFilter({
    required this.now,
    required this.platformKey,
    required this.appVersion,
    required this.isTesterBuild,
  });

  final DateTime now;
  final String platformKey;
  final AppVersion appVersion;
  final bool isTesterBuild;

  /// null = được hiện; ngược lại là lý do bị ẩn (tiếng Việt).
  String? explain(ContentMeta m) {
    if (!m.enabled) return 'enabled = false';
    if (m.startAt != null && now.isBefore(m.startAt!)) {
      return 'chưa tới startAt (${m.startAt})';
    }
    if (m.endAt != null && !now.isBefore(m.endAt!)) {
      return 'đã qua endAt (${m.endAt})';
    }
    if (m.platforms.isNotEmpty && !m.platforms.contains(platformKey)) {
      return 'không có nền tảng $platformKey trong platforms';
    }
    if (appVersion < m.minAppVersion) {
      return 'app $appVersion < minAppVersion ${m.minAppVersion}';
    }
    if (m.audience == Audience.testers && !isTesterBuild) {
      return 'audience = testers, đây không phải bản thử nghiệm';
    }
    return null;
  }

  bool isVisible(ContentMeta m) => explain(m) == null;

  /// Lọc rồi sắp xếp: priority giảm dần, cùng priority thì theo id.
  List<T> apply<T extends HasContentMeta>(Iterable<T> items) {
    final visible = items.where((e) => isVisible(e.meta)).toList()
      ..sort((a, b) {
        final p = b.meta.priority.compareTo(a.meta.priority);
        return p != 0 ? p : a.meta.id.compareTo(b.meta.id);
      });
    return visible;
  }
}
