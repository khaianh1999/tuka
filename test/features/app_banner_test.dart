import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/banners/domain/app_banner.dart';

void main() {
  test('AppBanner.fromDoc đọc đủ trường và giá trị mặc định', () {
    final banner = AppBanner.fromDoc('tet-vip', {
      'enabled': true,
      'priority': 15,
      'occasion': 'tet-2027',
      'placement': 'after_export',
      'title': 'Mở khóa gói Tết',
      'subtitle': 'Xuất video HD không watermark',
      'badge': 'ƯU ĐÃI',
      'image': 'occasions/tet-2027/hero.jpg',
      'actionRoute': '/vip',
    });

    expect(banner.id, 'tet-vip');
    expect(banner.meta.enabled, isTrue);
    expect(banner.meta.priority, 15);
    expect(banner.meta.occasion, 'tet-2027');
    expect(banner.placement, 'after_export');
    expect(banner.title, 'Mở khóa gói Tết');
    expect(banner.subtitle, 'Xuất video HD không watermark');
    expect(banner.badge, 'ƯU ĐÃI');
    expect(banner.actionRoute, '/vip');
    expect(banner.actionUrl, isNull);
  });
}
