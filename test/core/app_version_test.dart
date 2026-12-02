// Kiểm tra so sánh phiên bản – nền tảng của bắt buộc cập nhật.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/core/utils/app_version.dart';

void main() {
  group('AppVersion', () {
    test('so từng số, không so chuỗi', () {
      expect(AppVersion.parse('1.10.0') > AppVersion.parse('1.9.0'), isTrue);
    });
    test('thiếu phần coi như 0', () {
      expect(AppVersion.parse('1.2'), AppVersion.parse('1.2.0'));
    });
    test('bỏ build number và hậu tố', () {
      expect(AppVersion.parse('1.2.0+15'), const AppVersion(1, 2, 0));
      expect(AppVersion.parse('1.2.0-beta'), const AppVersion(1, 2, 0));
    });
    test('chuỗi sai -> 0.0.0, không ném lỗi', () {
      expect(AppVersion.parse('abc'), AppVersion.zero);
      expect(AppVersion.parse(null), AppVersion.zero);
    });
  });
}
