// ============================================================================
// Model của tính năng THIỆP CHÚC TẾT (tài liệu mục 4)
// ----------------------------------------------------------------------------
// greetingTemplates/{id}:
// {
//   "enabled": true, "priority": 10, "occasion": "tet-2027", "isPremium": false,
//   "name": "Đỏ son câu đối", "aspect": 0.8,              // rộng / cao (4:5)
//   "background": "greetings/do-son/bg.webp",
//   "coupletId": "thit-mo-dua-hanh",
//   "elements": [
//     { "key": "coupletLeft",  "type": "couplet", "side": "left",
//       "x": 0.12, "y": 0.52, "font": "Pattaya", "size": 0.052,
//       "color": "#F7D27A", "drag": "vertical" },
//     { "key": "title", "type": "text", "text": "Chúc Mừng Năm Mới",
//       "x": 0.5, "y": 0.40, "font": "DancingScript", "size": 0.10,
//       "color": "#FFF3D6", "drag": "free", "maxChars": 30 },
//     { "key": "sign", "type": "text", "text": "", "placeholder": "Gia đình …",
//       "x": 0.5, "y": 0.84, "font": "NotoSerifDisplay", "size": 0.045,
//       "color": "#FFF3D6", "drag": "free", "maxChars": 30 }
//   ]
// }
// x, y   : TÂM của chữ, tỷ lệ 0..1 theo khung thiệp -> đúng trên mọi màn hình.
// size   : cỡ chữ theo tỷ lệ CHIỀU RỘNG khung.
// drag   : free | vertical (câu đối) | none.
//
// couplets/{id}: { "enabled": true, "name": "Thịt mỡ dưa hành",
//                  "first": "Thịt mỡ dưa hành câu đối đỏ",     // vế trên, đặt BÊN PHẢI
//                  "second": "Cây nêu tràng pháo bánh chưng xanh" } // vế dưới, BÊN TRÁI
//
// fonts/{id}: { "enabled": true, "family": "Pattaya", "label": "Đậm nét",
//               "file": "fonts/Pattaya-Regular.ttf", "license": "OFL" }
// ============================================================================

import 'package:flutter/material.dart';

import '../../../core/utils/json_read.dart';
import '../../content/domain/content_meta.dart';
import '../../occasions/occasion.dart' show parseHexColor;

enum CardElementType { text, couplet }

enum DragMode { free, vertical, none }

@immutable
class CardElementSpec {
  const CardElementSpec({
    required this.key,
    required this.type,
    required this.x,
    required this.y,
    required this.font,
    required this.size,
    required this.color,
    required this.drag,
    this.text = '',
    this.placeholder = '',
    this.maxChars = 40,
    this.isRightSide = false,
  });

  factory CardElementSpec.fromMap(Map<String, dynamic> m) {
    final type =
        m.str('type') == 'couplet' ? CardElementType.couplet : CardElementType.text;
    final drag = switch (m.str('drag', 'free')) {
      'vertical' => DragMode.vertical,
      'none' => DragMode.none,
      _ => DragMode.free,
    };
    return CardElementSpec(
      key: m.str('key'),
      type: type,
      x: m.number('x', 0.5),
      y: m.number('y', 0.5),
      font: m.str('font', 'NotoSerifDisplay'),
      size: m.number('size', 0.06),
      color: parseHexColor(m.strOrNull('color')) ?? const Color(0xFFFFF3D6),
      drag: drag,
      text: m.str('text'),
      placeholder: m.str('placeholder'),
      maxChars: m.integer('maxChars', 40),
      isRightSide: m.str('side') == 'right',
    );
  }

  final String key;
  final CardElementType type;
  final double x;
  final double y;
  final String font;
  final double size;
  final Color color;
  final DragMode drag;
  final String text;
  final String placeholder;
  final int maxChars;

  /// Chỉ với câu đối: bên phải hiện vế trên, bên trái hiện vế dưới.
  final bool isRightSide;
}

@immutable
class GreetingTemplate implements HasContentMeta {
  const GreetingTemplate({
    required this.meta,
    required this.name,
    required this.background,
    required this.aspect,
    required this.isPremium,
    required this.elements,
    this.coupletId,
    this.tags = const [],
  });

  factory GreetingTemplate.fromDoc(String id, Map<String, dynamic> m) =>
      GreetingTemplate(
        meta: ContentMeta.fromMap(id, m),
        name: m.str('name', id),
        background: m.str('background'),
        aspect: m.number('aspect', 0.8),
        isPremium: m.boolean('isPremium'),
        coupletId: m.strOrNull('coupletId'),
        tags: m.strings('tags'),
        elements: m.objs('elements').map(CardElementSpec.fromMap).toList(),
      );

  @override
  final ContentMeta meta;
  final String name;
  final String background;

  /// Tỷ lệ rộng/cao. 0.8 = 4:5 (xuất 1080x1350).
  final double aspect;
  final bool isPremium;
  final String? coupletId;
  final List<CardElementSpec> elements;

  /// Nhãn lọc ở màn Chọn thiệp, vd ["Câu đối", "Gửi bố mẹ"].
  final List<String> tags;

  String get id => meta.id;
}

@immutable
class Couplet implements HasContentMeta {
  const Couplet({
    required this.meta,
    required this.name,
    required this.first,
    required this.second,
  });

  factory Couplet.fromDoc(String id, Map<String, dynamic> m) => Couplet(
        meta: ContentMeta.fromMap(id, m),
        name: m.str('name', id),
        first: m.str('first'),
        second: m.str('second'),
      );

  @override
  final ContentMeta meta;
  final String name;

  /// Vế trên – đặt bên PHẢI thiệp (đọc từ phải sang trái theo truyền thống).
  final String first;

  /// Vế dưới – đặt bên TRÁI.
  final String second;

  String get id => meta.id;
}

@immutable
class FontAsset implements HasContentMeta {
  const FontAsset({
    required this.meta,
    required this.family,
    required this.label,
    required this.file,
    required this.license,
  });

  factory FontAsset.fromDoc(String id, Map<String, dynamic> m) => FontAsset(
        meta: ContentMeta.fromMap(id, m),
        family: m.str('family', id),
        label: m.str('label'),
        file: m.str('file'),
        license: m.str('license'),
      );

  @override
  final ContentMeta meta;

  /// Tên family dùng trong TextStyle(fontFamily: ...).
  final String family;
  final String label;

  /// Đường dẫn file .ttf trong Firebase Storage. Rỗng = font đóng gói sẵn.
  final String file;
  final String license;
}

/// Gợi ý chữ cho thiệp (collection `wishes`):
/// { "enabled": true, "priority": 10, "occasion": "tet-2027",
///   "slot": "wish",                      // "title" (chữ chính) | "wish" (lời chúc)
///   "text": "An khang thịnh vượng" }
@immutable
class WishSuggestion implements HasContentMeta {
  const WishSuggestion({required this.meta, required this.slot, required this.text});

  factory WishSuggestion.fromDoc(String id, Map<String, dynamic> m) => WishSuggestion(
        meta: ContentMeta.fromMap(id, m),
        slot: m.str('slot', 'wish'),
        text: m.str('text'),
      );

  @override
  final ContentMeta meta;

  /// Khóa phần tử chữ trên mẫu thiệp mà gợi ý này điền vào.
  final String slot;
  final String text;
}
