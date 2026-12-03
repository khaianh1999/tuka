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
  /// Chỉ đúng cho MỘT bước kéo. Khi kéo liên tục, cộng dồn bằng [drift] trên
  /// vị trí "thô" rồi mới [snap] để hiển thị (xem CardEditorController.drag):
  /// nếu hút sau từng bước nhỏ, chữ đang ở giữa sẽ bị kéo về 0.5 mãi mãi.
  static CardPosition move({
    required CardPosition from,
    required double dx,
    required double dy,
    required DragMode mode,
  }) =>
      snap(drift(from: from, dx: dx, dy: dy, mode: mode), mode);

  /// Cộng (dx, dy) và giữ trong lề an toàn, KHÔNG hút vào giữa.
  static CardPosition drift({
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
        return CardPosition(
          (from.x + dx).clamp(safeMargin, 1 - safeMargin).toDouble(),
          (from.y + dy).clamp(safeMargin, 1 - safeMargin).toDouble(),
        );
    }
  }

  /// Hút vào đường giữa khi tâm chữ cách < [snapThreshold].
  static CardPosition snap(CardPosition raw, DragMode mode) {
    if (mode == DragMode.free && (raw.x - 0.5).abs() < snapThreshold) {
      return CardPosition(0.5, raw.y, snapped: true);
    }
    return CardPosition(raw.x, raw.y);
  }
}
