// Bộ lọc nội dung: enabled, khung giờ, nền tảng, phiên bản, audience.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/core/utils/app_version.dart';
import 'package:tuka/features/content/domain/content_filter.dart';
import 'package:tuka/features/content/domain/content_meta.dart';

void main() {
  final filter = ContentFilter(
    now: DateTime(2027, 1, 10),
    platformKey: 'ios',
    appVersion: const AppVersion(1, 1, 0),
    isTesterBuild: false,
  );
  ContentMeta meta(Map<String, dynamic> m) => ContentMeta.fromMap('x', {'enabled': true, ...m});

  test('mục hợp lệ được hiện', () => expect(filter.explain(meta({})), isNull));
  test('enabled = false bị ẩn', () {
    expect(filter.isVisible(ContentMeta.fromMap('x', {'enabled': false})), isFalse);
  });
  test('ngoài khung giờ bị ẩn', () {
    expect(filter.isVisible(meta({'startAt': '2027-02-01'})), isFalse);
    expect(filter.isVisible(meta({'endAt': '2027-01-05'})), isFalse);
  });
  test('sai nền tảng bị ẩn', () {
    expect(filter.isVisible(meta({'platforms': ['android']})), isFalse);
  });
  test('minAppVersion cao hơn app bị ẩn', () {
    expect(filter.isVisible(meta({'minAppVersion': '1.2.0'})), isFalse);
  });
  test('audience testers chỉ hiện ở bản thử nghiệm', () {
    expect(filter.isVisible(meta({'audience': 'testers'})), isFalse);
  });
}
