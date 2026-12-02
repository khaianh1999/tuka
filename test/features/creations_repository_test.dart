import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/my_creations/domain/creation_item.dart';

void main() {
  test('CreationItem toJson / fromJson giữ nguyên toàn bộ dữ liệu', () {
    final dt = DateTime(2026, 12, 2, 21, 30);
    final item = CreationItem(
      id: 'vid_123',
      type: CreationType.video,
      title: '2026 của nhà mình',
      templateName: 'Đào nở',
      filePath: '/data/creations/vid_123.mp4',
      thumbnailPath: '/data/creations/vid_123_thumb.jpg',
      durationSeconds: 42,
      isHd: true,
      createdAt: dt,
    );

    final decoded = CreationItem.fromJson(item.toJson());
    expect(decoded.id, item.id);
    expect(decoded.type, CreationType.video);
    expect(decoded.title, item.title);
    expect(decoded.templateName, item.templateName);
    expect(decoded.filePath, item.filePath);
    expect(decoded.thumbnailPath, item.thumbnailPath);
    expect(decoded.durationSeconds, 42);
    expect(decoded.durationLabel, '0:42');
    expect(decoded.isHd, isTrue);
    expect(decoded.createdAt, dt);
  });

  test('relativeDateLabel định dạng hôm nay, hôm qua và ngày cụ thể', () {
    final now = DateTime(2026, 12, 10, 15, 0);
    CreationItem at(DateTime d) => CreationItem(
          id: '1',
          type: CreationType.card,
          title: 'Thiệp',
          templateName: 'Đỏ son',
          filePath: 'a.png',
          createdAt: d,
        );

    expect(at(DateTime(2026, 12, 10, 8, 0)).relativeDateLabel(now), 'hôm nay');
    expect(at(DateTime(2026, 12, 9, 23, 0)).relativeDateLabel(now), 'hôm qua');
    expect(at(DateTime(2026, 12, 5, 10, 0)).relativeDateLabel(now), '5/12/2026');
  });
}
