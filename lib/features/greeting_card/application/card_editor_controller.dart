// ============================================================================
// CardEditorController – trạng thái màn Sửa thiệp (màn 17)
// ----------------------------------------------------------------------------
// Khởi tạo từ GreetingTemplate (Firestore). Mọi thao tác của người dùng chỉ
// đổi state ở đây; widget CardCanvas chỉ việc vẽ lại theo state.
//   select(key)          chạm chọn một chữ / câu đối
//   drag(key, dx, dy)    kéo (dx, dy theo tỷ lệ khung) – áp CardLayout
//   setText / setFont    sửa chữ, đổi font của phần đang chọn
//   setCouplet(id)       đổi cặp câu đối
//   reset()              về vị trí gốc của mẫu
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../data/greeting_repository.dart';
import '../domain/card_layout.dart';
import '../domain/greeting_models.dart';

/// Khóa đặc biệt khi người dùng chọn câu đối (2 bên đi cùng nhau khi đổi font).
const kCoupletSelection = '__couplet__';

@immutable
class ElementState {
  const ElementState({
    required this.text,
    required this.pos,
    required this.font,
    this.scale = 1.0,
  });

  final String text;
  final CardPosition pos;
  final String font;
  final double scale;

  ElementState copyWith({
    String? text,
    CardPosition? pos,
    String? font,
    double? scale,
  }) =>
      ElementState(
        text: text ?? this.text,
        pos: pos ?? this.pos,
        font: font ?? this.font,
        scale: scale ?? this.scale,
      );
}

@immutable
class CardEditorState {
  const CardEditorState({
    required this.template,
    required this.elements,
    required this.selectedKey,
    this.coupletId,
    this.backgroundOverride,
    this.customCoupletFirst,
    this.customCoupletSecond,
    this.showYear = false,
    this.yearText = 'Xuân Đinh Mùi 2027',
    this.snapping = false,
    this.exporting = false,
  });

  final GreetingTemplate template;
  final Map<String, ElementState> elements;

  /// key của phần tử đang chọn, hoặc [kCoupletSelection].
  final String? selectedKey;
  final String? coupletId;
  final String? backgroundOverride;
  final String? customCoupletFirst;
  final String? customCoupletSecond;
  final bool showYear;
  final String yearText;

  /// Đang hút vào đường giữa -> vẽ vạch dẫn.
  final bool snapping;

  /// Đang chụp ảnh xuất -> ẩn viền chọn và vạch dẫn.
  final bool exporting;

  String get effectiveBackground => backgroundOverride ?? template.background;

  CardElementSpec? get selectedSpec {
    for (final e in template.elements) {
      if (e.key == selectedKey) return e;
    }
    return null;
  }

  bool get isCoupletSelected => selectedKey == kCoupletSelection;

  CardEditorState copyWith({
    Map<String, ElementState>? elements,
    String? selectedKey,
    String? coupletId,
    String? backgroundOverride,
    String? customCoupletFirst,
    String? customCoupletSecond,
    bool clearCustomCouplet = false,
    bool? showYear,
    String? yearText,
    bool? snapping,
    bool? exporting,
  }) =>
      CardEditorState(
        template: template,
        elements: elements ?? this.elements,
        selectedKey: selectedKey ?? this.selectedKey,
        coupletId: coupletId ?? this.coupletId,
        backgroundOverride: backgroundOverride ?? this.backgroundOverride,
        customCoupletFirst:
            clearCustomCouplet ? null : (customCoupletFirst ?? this.customCoupletFirst),
        customCoupletSecond:
            clearCustomCouplet ? null : (customCoupletSecond ?? this.customCoupletSecond),
        showYear: showYear ?? this.showYear,
        yearText: yearText ?? this.yearText,
        snapping: snapping ?? this.snapping,
        exporting: exporting ?? this.exporting,
      );
}

class CardEditorController extends AutoDisposeFamilyNotifier<CardEditorState?, String> {
  final _log = AppLogger.tag('CardEditor');

  // Vị trí "thô" (chưa hút vào giữa) của phần tử đang kéo, cộng dồn suốt một
  // lần kéo. Hiển thị = CardLayout.snap(thô).
  String? _dragKey;
  CardPosition? _dragRaw;

  @override
  CardEditorState? build(String templateId) {
    final t = ref.watch(greetingTemplateByIdProvider(templateId));
    if (t == null) {
      _log.w('Không tìm thấy mẫu thiệp $templateId (chưa tải hoặc đã tắt)');
      return null;
    }
    _log.i('Mở mẫu thiệp ${t.id} với ${t.elements.length} phần tử');
    return CardEditorState(
      template: t,
      elements: _initial(t),
      selectedKey: t.elements
          .where((e) => e.type == CardElementType.text)
          .map((e) => e.key)
          .firstOrNull,
      coupletId: t.coupletId,
    );
  }

  Map<String, ElementState> _initial(GreetingTemplate t) => {
        for (final e in t.elements)
          e.key: ElementState(text: e.text, pos: CardPosition(e.x, e.y), font: e.font),
      };

  void select(String key) {
    final s = state;
    if (s == null) return;
    final spec = s.template.elements.firstWhere((e) => e.key == key);
    state = s.copyWith(
      selectedKey: spec.type == CardElementType.couplet ? kCoupletSelection : key,
    );
  }

  void drag(String key, double dx, double dy) {
    final s = state;
    if (s == null) return;
    final spec = s.template.elements.firstWhere((e) => e.key == key);
    final cur = s.elements[key]!;
    if (_dragKey != key || _dragRaw == null) {
      _dragKey = key;
      _dragRaw = cur.pos;
    }
    final raw = CardLayout.drift(from: _dragRaw!, dx: dx, dy: dy, mode: spec.drag);
    _dragRaw = raw;
    final next = CardLayout.snap(raw, spec.drag);
    state = s.copyWith(
      elements: {...s.elements, key: cur.copyWith(pos: next)},
      snapping: next.snapped,
    );
  }

  void endDrag() {
    _dragKey = null;
    _dragRaw = null;
    final s = state;
    if (s == null) return;
    if (s.snapping) state = s.copyWith(snapping: false);
    final key = s.selectedKey;
    if (key != null && s.elements[key] != null) {
      _log.d('Thả $key tại ${s.elements[key]!.pos}');
    }
  }

  void setText(String value) {
    final s = state;
    final spec = s?.selectedSpec;
    if (s == null || spec == null || spec.type != CardElementType.text) return;
    final text = value.length > spec.maxChars ? value.substring(0, spec.maxChars) : value;
    state = s.copyWith(
      elements: {...s.elements, spec.key: s.elements[spec.key]!.copyWith(text: text)},
    );
  }

  void setFont(String family) {
    final s = state;
    if (s == null) return;
    final keys = s.isCoupletSelected
        ? s.template.elements
            .where((e) => e.type == CardElementType.couplet)
            .map((e) => e.key)
        : [if (s.selectedKey != null) s.selectedKey!];
    final next = {...s.elements};
    for (final k in keys) {
      next[k] = next[k]!.copyWith(font: family);
    }
    _log.d('Đổi font ${keys.join(',')} -> $family');
    state = s.copyWith(elements: next);
  }

  void setCouplet(String id) {
    final s = state;
    if (s == null) return;
    _log.d('Đổi câu đối -> $id');
    state = s.copyWith(coupletId: id, clearCustomCouplet: true);
  }

  void setCustomCouplet({String? first, String? second}) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(
      customCoupletFirst: first ?? s.customCoupletFirst,
      customCoupletSecond: second ?? s.customCoupletSecond,
    );
  }

  void setScale(double scale) {
    final s = state;
    if (s == null) return;
    final clamped = scale.clamp(0.65, 1.6).toDouble();
    final keys = s.isCoupletSelected
        ? s.template.elements
            .where((e) => e.type == CardElementType.couplet)
            .map((e) => e.key)
        : [if (s.selectedKey != null) s.selectedKey!];
    final next = {...s.elements};
    for (final k in keys) {
      final el = next[k];
      if (el != null) next[k] = el.copyWith(scale: clamped);
    }
    state = s.copyWith(elements: next);
  }

  void adjustScale(double delta) {
    final s = state;
    if (s == null) return;
    final current = s.isCoupletSelected
        ? s.elements.entries
                .where((e) => s.template.elements
                    .any((x) => x.key == e.key && x.type == CardElementType.couplet))
                .map((e) => e.value.scale)
                .firstOrNull ??
            1.0
        : (s.selectedKey == null ? 1.0 : (s.elements[s.selectedKey]?.scale ?? 1.0));
    setScale(current + delta);
  }

  void setBackground(String path) {
    final s = state;
    if (s == null) return;
    _log.d('Đổi nền thiệp -> $path');
    state = s.copyWith(backgroundOverride: path);
  }

  void toggleYear() {
    final s = state;
    if (s == null) return;
    state = s.copyWith(showYear: !s.showYear);
  }

  void setExporting(bool v) {
    final s = state;
    if (s != null) state = s.copyWith(exporting: v);
  }

  void reset() {
    final s = state;
    if (s == null) return;
    final fresh = _initial(s.template);
    // Giữ chữ người dùng đã sửa và font đã chọn, trả vị trí & cỡ về gốc.
    state = s.copyWith(
      elements: {
        for (final e in s.elements.entries)
          e.key: e.value.copyWith(pos: fresh[e.key]!.pos, scale: 1.0),
      },
      snapping: false,
    );
    _log.i('Về vị trí gốc');
  }
}

final cardEditorProvider = NotifierProvider.autoDispose
    .family<CardEditorController, CardEditorState?, String>(
  CardEditorController.new,
  name: 'cardEditorProvider',
);
