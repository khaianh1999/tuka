// ============================================================================
// CardLayout – quy tắc kéo thả chữ trên thiệp (thuần Dart, có unit test)
// ----------------------------------------------------------------------------
// - Lề an toàn 6%: tâm chữ không ra sát mép.
// - Hút vào đường giữa khi cách < 2.5% chiều rộng (trả cờ snapped để vẽ vạch).
// - Câu đối (vertical): giữ nguyên x, chỉ đổi y trong [0.28, 0.74].
// - none: không di chuyển.
// ============================================================================

import 'package:flutter/foundation.dart';

import 'greeting_models.dart';

@immutable
class CardPosition {
  const CardPosition(this.x, this.y, {this.snapped = false});

  final double x;
  final double y;

  /// true khi vừa hút vào đường giữa (để UI vẽ vạch dẫn).
  final bool snapped;

  @override
  bool operator ==(Object other) =>
      other is CardPosition && other.x == x && other.y == y && other.snapped == snapped;

  @override
  int get hashCode => Object.hash(x, y, snapped);

  @override
  String toString() =>
      'CardPosition(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)}${snapped ? ', snap' : ''})';
}

abstract final class CardLayout {
  static const safeMargin = 0.06;
  static const snapThreshold = 0.025;
  static const coupletMinY = 0.28;
  static const coupletMaxY = 0.74;

  /// Vị trí mới sau khi kéo một đoạn (dx, dy) tính theo tỷ lệ khung.
  static CardPosition move({
    required CardPosition from,
    required double dx,
    required double dy,
    required DragMode mode,
  }) {
    switch (mode) {
      case DragMode.none:
        return CardPosition(from.x, from.y);
      case DragMode.vertical:
        return CardPosition(
          from.x,
          (from.y + dy).clamp(coupletMinY, coupletMaxY).toDouble(),
        );
      case DragMode.free:
        var x = (from.x + dx).clamp(safeMargin, 1 - safeMargin).toDouble();
        final y = (from.y + dy).clamp(safeMargin, 1 - safeMargin).toDouble();
        var snapped = false;
        if ((x - 0.5).abs() < snapThreshold) {
          x = 0.5;
          snapped = true;
        }
        return CardPosition(x, y, snapped: snapped);
    }
  }
}
