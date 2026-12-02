// Quy tắc chặn toàn màn hình: chỉ chặn khi app NHỎ HƠN minVersion.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/core/platform/app_info.dart';
import 'package:tuka/core/utils/app_version.dart';
import 'package:tuka/features/remote_config/domain/remote_app_config.dart';

AppInfo _app(String v, {String platform = 'android'}) => AppInfo(
      version: AppVersion.parse(v),
      buildNumber: '1',
      packageName: 'vn.tuka.app',
      platformKey: platform,
    );

void main() {
  final config = ForceUpdateConfig.fromMap({
    'enabled': true,
    'android': {'minVersion': '1.2.0'},
    'ios': {'minVersion': '1.3.0'},
  });

  test('bản cũ hơn bị chặn', () {
    expect(config.isBlocking(_app('1.1.9')), isTrue);
  });
  test('đã cập nhật đúng bản yêu cầu thì không bị chặn', () {
    expect(config.isBlocking(_app('1.2.0')), isFalse);
    expect(config.isBlocking(_app('1.4.0')), isFalse);
  });
  test('minVersion riêng từng nền tảng', () {
    expect(config.isBlocking(_app('1.2.5', platform: 'ios')), isTrue);
  });
  test('tắt enabled thì không chặn ai', () {
    final off = ForceUpdateConfig.fromMap({
      'enabled': false,
      'android': {'minVersion': '9.0.0'},
    });
    expect(off.isBlocking(_app('1.0.0')), isFalse);
  });
  test('thiếu document -> cấu hình mặc định, mọi tính năng bật', () {
    expect(RemoteAppConfig.fallback.forceUpdate.enabled, isFalse);
    expect(RemoteAppConfig.fallback.isFeatureOn(FeatureKeys.giftShop), isTrue);
  });
}
