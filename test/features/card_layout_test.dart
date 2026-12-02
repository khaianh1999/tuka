// Quy tắc kéo thả chữ trên thiệp.
import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/greeting_card/domain/card_layout.dart';
import 'package:tuka/features/greeting_card/domain/greeting_models.dart';

void main() {
  test('không ra ngoài lề an toàn', () {
    final p = CardLayout.move(
      from: const CardPosition(0.1, 0.1), dx: -0.5, dy: -0.5, mode: DragMode.free);
    expect(p.x, CardLayout.safeMargin);
    expect(p.y, CardLayout.safeMargin);
  });
  test('hút vào đường giữa', () {
    final p = CardLayout.move(
      from: const CardPosition(0.45, 0.4), dx: 0.04, dy: 0, mode: DragMode.free);
    expect(p.x, 0.5);
    expect(p.snapped, isTrue);
  });
  test('câu đối chỉ đi dọc và trong giới hạn', () {
    final p = CardLayout.move(
      from: const CardPosition(0.12, 0.5), dx: 0.3, dy: 0.9, mode: DragMode.vertical);
    expect(p.x, 0.12);
    expect(p.y, CardLayout.coupletMaxY);
  });
}
