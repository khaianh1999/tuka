// ============================================================================
// CardCanvas – vẽ một tấm thiệp từ GreetingTemplate + trạng thái chỉnh sửa
// ----------------------------------------------------------------------------
// Dùng cho cả thumbnail (editable: false) và màn sửa (editable: true).
// Vị trí lưu theo tỷ lệ 0..1 nên vẽ đúng ở mọi kích thước khung.
// Kéo: GestureDetector.onPanUpdate -> delta pixel / kích thước khung -> tỷ lệ.
//
// Khung thiệp nằm trong ListView dọc. Mặc định ListView nhận cử chỉ dọc sau
// touchSlop (~8px trên Android) còn Pan cần 2*touchSlop, nên kéo chữ theo chiều
// dọc bị ListView "cướp" (trang cuộn, chữ đứng yên). Vì vậy khi editable, giảm
// touchSlop cho riêng khung thiệp để Pan thắng trước.
// ============================================================================

import 'package:flutter/gestures.dart' show DeviceGestureSettings, kTouchSlop;
import 'package:flutter/material.dart';

import '../../../../core/widgets/storage_image.dart';
import '../../application/card_editor_controller.dart';
import '../../domain/greeting_models.dart';
import 'couplet_banner.dart';

class CardCanvas extends StatelessWidget {
  const CardCanvas({
    super.key,
    required this.state,
    required this.couplet,
    this.editable = false,
    this.showWatermark = true,
    this.onSelect,
    this.onDoubleTapText,
    this.onDrag,
    this.onDragEnd,
  });

  final CardEditorState state;
  final Couplet? couplet;
  final bool editable;
  final bool showWatermark;
  final void Function(String key)? onSelect;
  final VoidCallback? onDoubleTapText;
  final void Function(String key, double dx, double dy)? onDrag;
  final VoidCallback? onDragEnd;

  @override
  Widget build(BuildContext context) {
    final t = state.template;
    return AspectRatio(
      aspectRatio: t.aspect,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final h = box.maxHeight;
          final showUi = editable && !state.exporting;

          final stack = Stack(
            children: [
              Positioned.fill(child: StorageImage(state.effectiveBackground)),
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    margin: EdgeInsets.all(w * 0.03),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0x8CE8B931)),
                      borderRadius: BorderRadius.circular(w * 0.03),
                    ),
                  ),
                ),
              ),
              if (state.showYear && state.yearText.isNotEmpty)
                Positioned(
                  top: h * 0.08,
                  left: w * 0.1,
                  right: w * 0.1,
                  child: IgnorePointer(
                    child: Text(
                      state.yearText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'NotoSerifDisplay',
                        fontSize: w * 0.036,
                        fontWeight: FontWeight.w600,
                        letterSpacing: w * 0.005,
                        color: const Color(0xE6F7D27A),
                        shadows: const [Shadow(blurRadius: 8, color: Color(0x80000000))],
                      ),
                    ),
                  ),
                ),
              if (showUi && state.snapping)
                Positioned(
                  left: w / 2,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 1, color: const Color(0xB3FFF3D6)),
                ),
              for (final spec in t.elements) _positioned(spec, w, h, showUi),
              if (showWatermark)
                Positioned(
                  right: w * 0.05,
                  bottom: w * 0.04,
                  child: Text(
                    'TuKA',
                    style: TextStyle(
                      fontFamily: 'NotoSerifDisplay',
                      fontSize: w * 0.03,
                      color: const Color(0xB3FFF3D6),
                    ),
                  ),
                ),
            ],
          );
          return ClipRRect(
            borderRadius: BorderRadius.circular(showUi ? 16 : 0),
            child: editable ? _eagerDrag(context, stack) : stack,
          );
        },
      ),
    );
  }

  /// Pan thắng ListView: panSlop = 2 * touchSlop phải nhỏ hơn touchSlop của
  /// ListView, nên dùng 1/3 touchSlop của máy cho khung thiệp.
  Widget _eagerDrag(BuildContext context, Widget child) {
    final mq = MediaQuery.of(context);
    final base = mq.gestureSettings.touchSlop ?? kTouchSlop;
    return MediaQuery(
      data: mq.copyWith(gestureSettings: DeviceGestureSettings(touchSlop: base / 3)),
      child: child,
    );
  }

  Widget _positioned(CardElementSpec spec, double w, double h, bool showUi) {
    final el = state.elements[spec.key];
    if (el == null) return const SizedBox.shrink();
    final selected = showUi &&
        (state.selectedKey == spec.key ||
            (state.isCoupletSelected && spec.type == CardElementType.couplet));

    final Widget content;
    if (spec.type == CardElementType.couplet) {
      final line = spec.isRightSide
          ? (state.customCoupletFirst ?? couplet?.first)
          : (state.customCoupletSecond ?? couplet?.second);
      content = CoupletBanner(
        line: line ?? '',
        fontFamily: el.font,
        fontSize: spec.size * w * el.scale,
        color: spec.color,
        width: w * 0.14 * el.scale.clamp(0.85, 1.3),
      );
    } else {
      final empty = el.text.trim().isEmpty;
      content = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: w * 0.62),
        child: Text(
          empty ? (showUi ? spec.placeholder : '') : el.text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: el.font,
            fontSize: spec.size * w * el.scale,
            height: 1.12,
            color: empty ? spec.color.withValues(alpha: 0.5) : spec.color,
            shadows: const [Shadow(blurRadius: 10, color: Color(0x73000000))],
          ),
        ),
      );
    }

    // Ô chữ trống (vd ký tên) chỉ hiện gợi ý mờ khi sửa và KHÔNG có trong ảnh
    // xuất ra -> viền mờ để người dùng biết đây là ô chưa điền.
    final emptySlot = showUi && spec.type != CardElementType.couplet && (el.text.trim().isEmpty);
    final decorated = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        border: selected
            ? Border.all(color: const Color(0xF2FFF3D6), width: 1.2)
            : emptySlot
                ? Border.all(color: spec.color.withValues(alpha: 0.35))
                : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: content,
    );

    // Key cố định: vạch dẫn giữa (state.snapping) được chèn/bỏ khỏi Stack NGAY
    // TRONG lúc kéo. Không có key, Flutter ghép lại theo vị trí nên cử chỉ kéo
    // đang chạy bị chuyển sang ô chữ bên cạnh (kéo ô này, ô khác chạy).
    return Positioned(
      key: ValueKey('card-element-${spec.key}'),
      left: el.pos.x * w,
      top: el.pos.y * h,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: editable
            ? Semantics(
                label: spec.type == CardElementType.couplet
                    ? 'Câu đối, kéo lên xuống để di chuyển'
                    : 'Chữ, kéo để di chuyển, chạm để sửa',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect?.call(spec.key),
                  onDoubleTap: spec.type == CardElementType.text
                      ? () {
                          onSelect?.call(spec.key);
                          onDoubleTapText?.call();
                        }
                      : null,
                  onPanStart: (_) => onSelect?.call(spec.key),
                  onPanUpdate: (d) => onDrag?.call(spec.key, d.delta.dx / w, d.delta.dy / h),
                  onPanEnd: (_) => onDragEnd?.call(),
                  onPanCancel: () => onDragEnd?.call(),
                  child: decorated,
                ),
              )
            : decorated,
      ),
    );
  }
}
