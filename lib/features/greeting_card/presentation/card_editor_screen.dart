// ============================================================================
// Màn 17 – Sửa thiệp (kéo thả chữ, sửa chữ, đổi câu đối, đổi font, lưu ảnh)
// ----------------------------------------------------------------------------
// Luồng lưu: setExporting(true) -> chờ 1 frame (ẩn viền chọn) -> chụp
// RepaintBoundary ở 1080 px -> lưu thư viện ảnh -> sang màn Chia sẻ.
// Font: khi vào màn, nạp trước tất cả font của mẫu để chọn là đổi ngay.
// ============================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/analytics/app_analytics.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/storage_image.dart';
import '../../my_creations/data/creations_repository.dart';
import '../../premium/data/purchase_service.dart';
import '../application/card_editor_controller.dart';
import '../data/card_exporter.dart';
import '../data/font_service.dart';
import '../data/greeting_repository.dart';
import '../domain/greeting_models.dart';
import 'widgets/card_canvas.dart';

class CardEditorScreen extends ConsumerStatefulWidget {
  const CardEditorScreen({super.key, required this.templateId});

  final String templateId;

  @override
  ConsumerState<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends ConsumerState<CardEditorScreen> {
  static final _log = AppLogger.tag('CardEditorScreen');
  final _boundary = GlobalKey();
  final _textCtrl = TextEditingController();
  final _textFocus = FocusNode();
  final _coupletRightCtrl = TextEditingController();
  final _coupletLeftCtrl = TextEditingController();
  bool _saving = false;
  bool _editingCustomCouplet = false;

  @override
  void initState() {
    super.initState();
    unawaited(_preloadFonts());
    // Điền ô nhập theo phần tử được chọn sẵn khi mở màn.
    WidgetsBinding.instance.addPostFrameCallback((_) => _fillText());
  }

  /// Đổ chữ của phần tử đang chọn vào ô nhập (gọi khi đổi lựa chọn).
  void _fillText() {
    final st = ref.read(cardEditorProvider(widget.templateId));
    final key = st?.selectedKey;
    _textCtrl.text = key == null ? '' : (st?.elements[key]?.text ?? '');
  }

  Future<void> _preloadFonts() async {
    final ready = await ref.read(cardFontsReadyProvider.future);
    _log.d('Font sẵn sàng: ${ready.join(', ')}');
    if (mounted) setState(() {}); // vẽ lại với font vừa nạp
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _textFocus.dispose();
    _coupletRightCtrl.dispose();
    _coupletLeftCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ctrl = ref.read(cardEditorProvider(widget.templateId).notifier);
    final st = ref.read(cardEditorProvider(widget.templateId));
    final isVip = ref.read(isVipProvider);
    setState(() => _saving = true);
    ctrl.setExporting(true);
    await WidgetsBinding.instance.endOfFrame;
    try {
      final file = await CardExporter.exportAndSave(_boundary);
      if (st != null) {
        final title = st.elements['title']?.text.trim() ?? '';
        await ref.read(myCreationsProvider.notifier).saveCard(
              sourceImage: file,
              title: title.isEmpty ? st.template.name : title,
              templateName: st.template.name,
              isVip: isVip,
            );
        unawaited(AppAnalytics.cardExported(
          templateId: st.template.id,
          isVip: isVip,
        ));
      }
      if (mounted) context.pushReplacement(Routes.share, extra: file.path);
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.userMessage)));
      }
    } finally {
      ctrl.setExporting(false);
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Nhãn tiếng Việt cho "ĐANG SỬA: …" theo khoá phần tử của mẫu.
  static String _selectionLabel(CardEditorState s) {
    if (s.isCoupletSelected) return 'CÂU ĐỐI';
    final key = s.selectedSpec?.key ?? '';
    return switch (key) {
      'title' => 'CHỮ CHÍNH',
      'wish' => 'LỜI CHÚC',
      'sign' => 'KÝ TÊN',
      _ => key.toUpperCase(),
    };
  }

  Widget _header(BuildContext context, {VoidCallback? onReset}) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Transform.translate(
            offset: const Offset(-10, 0),
            child: IconButton(
              tooltip: 'Quay lại',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
              color: AppColors.ivory,
              onPressed: () => context.canPop() ? context.pop() : context.go(Routes.cardGallery),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text('Sửa thiệp', style: AppTheme.display(20), textAlign: TextAlign.center),
            ),
          ),
          Transform.translate(
            offset: const Offset(10, 0),
            child: IconButton(
              tooltip: 'Về vị trí gốc',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.restart_alt_rounded, size: 22),
              color: AppColors.ivory,
              onPressed: onReset,
            ),
          ),
        ],
      ),
    );
  }

  /// Ô chọn viên thuốc bo 14 (câu đối, font): viền vàng + nền vàng nhạt khi chọn.
  BoxDecoration _chipDecoration(Color accent, bool on) => BoxDecoration(
        color: on ? accent.withValues(alpha: 0.14) : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: on ? accent : AppColors.ivory.withValues(alpha: 0.12),
          width: on ? 1.5 : 1,
        ),
      );

  @override
  Widget build(BuildContext context) {
    // Đổi phần tử đang chọn -> nạp lại chữ vào ô nhập (không làm trong build).
    ref.listen<String?>(
      cardEditorProvider(widget.templateId).select((st) => st?.selectedKey),
      (_, __) => _fillText(),
    );
    final s = ref.watch(cardEditorProvider(widget.templateId));
    final ctrl = ref.read(cardEditorProvider(widget.templateId).notifier);
    final occ = s?.template.meta.occasion;
    final couplets = [
      for (final c in ref.watch(coupletsProvider).valueOrNull ?? const <Couplet>[])
        if (sameOccasion(c.meta.occasion, occ)) c,
    ];
    final wishes = ref.watch(wishSuggestionsProvider).valueOrNull ?? const <WishSuggestion>[];
    final fonts = ref.watch(cardFontsProvider).valueOrNull ?? const [];
    final isVip = ref.watch(isVipProvider);
    final allTemplates = ref.watch(greetingTemplatesProvider).valueOrNull ?? const [];
    final accent = Theme.of(context).colorScheme.primary;

    if (s == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                _header(context),
                const Expanded(child: Center(child: CircularProgressIndicator())),
              ],
            ),
          ),
        ),
      );
    }
    Couplet? couplet;
    for (final c in couplets) {
      if (c.id == s.coupletId) couplet = c;
    }
    final spec = s.selectedSpec;
    final currentFont = s.isCoupletSelected
        ? s.elements.entries
            .firstWhere((e) => s.template.elements
                .any((x) => x.key == e.key && x.type == CardElementType.couplet))
            .value
            .font
        : (s.selectedKey == null ? null : s.elements[s.selectedKey]?.font);
    final currentScale = s.isCoupletSelected
        ? s.elements.entries
                .where((e) => s.template.elements
                    .any((x) => x.key == e.key && x.type == CardElementType.couplet))
                .map((e) => e.value.scale)
                .firstOrNull ??
            1.0
        : (s.selectedKey == null ? 1.0 : (s.elements[s.selectedKey]?.scale ?? 1.0));
    final bgChoices = [
      for (final t in allTemplates)
        if (sameOccasion(t.meta.occasion, occ) && (!t.isPremium || isVip)) t,
    ];

    void openBackgroundPicker() {
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Chọn nền thiệp', style: AppTheme.display(20)),
                const SizedBox(height: 14),
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: bgChoices.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final t = bgChoices[i];
                      final on = s.effectiveBackground == t.background;
                      return GestureDetector(
                        onTap: () {
                          ctrl.setBackground(t.background);
                          Navigator.of(ctx).pop();
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 88,
                              height: 110,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: on ? accent : AppColors.hairline,
                                  width: on ? 2 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: StorageImage(t.background),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 88,
                              child: Text(
                                t.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            children: [
              _header(context, onReset: ctrl.reset),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 12),
                  children: [
                    // Viền vàng + bóng nằm NGOÀI RepaintBoundary nên không vào ảnh xuất.
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 330),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.55),
                                blurRadius: 50,
                                offset: const Offset(0, 24),
                              ),
                            ],
                          ),
                          foregroundDecoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: accent.withValues(alpha: 0.35)),
                          ),
                          child: RepaintBoundary(
                            key: _boundary,
                            child: CardCanvas(
                              state: s,
                              couplet: couplet,
                              editable: true,
                              showWatermark: !isVip,
                              onSelect: ctrl.select,
                              onDoubleTapText: () => _textFocus.requestFocus(),
                              onDrag: ctrl.drag,
                              onDragEnd: ctrl.endDrag,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'Kéo chữ để di chuyển · chạm để chọn và sửa',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _ToolChip(
                            label: 'A-',
                            accent: accent,
                            onTap: () => ctrl.adjustScale(-0.1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '${(currentScale * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          _ToolChip(
                            label: 'A+',
                            accent: accent,
                            onTap: () => ctrl.adjustScale(0.1),
                          ),
                          const SizedBox(width: 8),
                          _ToolChip(
                            label: 'Hiện năm',
                            selected: s.showYear,
                            accent: accent,
                            onTap: ctrl.toggleYear,
                          ),
                          if (bgChoices.length > 1) ...[
                            const SizedBox(width: 8),
                            _ToolChip(
                              label: 'Đổi nền',
                              icon: Icons.wallpaper_outlined,
                              accent: accent,
                              onTap: openBackgroundPicker,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'ĐANG SỬA: ${_selectionLabel(s)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.12 * 12,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (s.isCoupletSelected) ...[
                      SizedBox(
                        height: 48,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: couplets.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final c = couplets[i];
                            final on = c.id == s.coupletId;
                            return Semantics(
                              button: true,
                              selected: on,
                              inMutuallyExclusiveGroup: true,
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => ctrl.setCouplet(c.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    alignment: Alignment.center,
                                    decoration: _chipDecoration(accent, on),
                                    child: Text(
                                      c.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.ivory,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _editingCustomCouplet = !_editingCustomCouplet;
                              if (_editingCustomCouplet) {
                                _coupletRightCtrl.text =
                                    s.customCoupletFirst ?? couplet?.first ?? '';
                                _coupletLeftCtrl.text =
                                    s.customCoupletSecond ?? couplet?.second ?? '';
                              }
                            });
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            foregroundColor: accent,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: Text(
                            _editingCustomCouplet ? 'Ẩn sửa câu đối' : 'Tự sửa chữ câu đối',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      if (_editingCustomCouplet) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _coupletLeftCtrl,
                                maxLength: 40,
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  hintText: 'Vế trái',
                                  counterText: '',
                                  isDense: true,
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                                onChanged: (v) => ctrl.setCustomCouplet(second: v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _coupletRightCtrl,
                                maxLength: 40,
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  hintText: 'Vế phải',
                                  counterText: '',
                                  isDense: true,
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                ),
                                onChanged: (v) => ctrl.setCustomCouplet(first: v),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ] else if (spec != null)
                      Semantics(
                        label: 'Nội dung chữ',
                        child: TextField(
                          controller: _textCtrl,
                          focusNode: _textFocus,
                          maxLength: spec.maxChars,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: spec.placeholder,
                            counterText: '',
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                          onChanged: ctrl.setText,
                        ),
                      ),
                    // Gợi ý chữ có sẵn cho phần đang sửa (chữ chính / lời chúc).
                    if (!s.isCoupletSelected && spec != null)
                      Builder(builder: (context) {
                        final options = [
                          for (final w in wishes)
                            if (w.slot == spec.key && sameOccasion(w.meta.occasion, occ)) w.text,
                        ];
                        if (options.isEmpty) return const SizedBox.shrink();
                        final current = s.elements[spec.key]?.text;
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: SizedBox(
                            height: 44,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: options.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final text = options[i];
                                final on = text == current;
                                return Semantics(
                                  button: true,
                                  selected: on,
                                  label: 'Dùng gợi ý: $text',
                                  excludeSemantics: true,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () {
                                        ctrl.setText(text);
                                        _textCtrl.text = text;
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        alignment: Alignment.center,
                                        decoration: _chipDecoration(accent, on),
                                        child: Text(
                                          text,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.ivory,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      }),
                    const SizedBox(height: 12),
                    Semantics(
                      label: 'Font chữ',
                      container: true,
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          mainAxisExtent: 52,
                        ),
                        itemCount: fonts.length,
                        itemBuilder: (context, i) {
                          final f = fonts[i];
                          final on = f.family == currentFont;
                          return Semantics(
                            button: true,
                            selected: on,
                            inMutuallyExclusiveGroup: true,
                            label: f.label.isEmpty ? f.family : '${f.label}, ${f.family}',
                            excludeSemantics: true,
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => ctrl.setFont(f.family),
                                child: Ink(
                                  decoration: _chipDecoration(accent, on),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Xuân',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontFamily: f.family,
                                          fontSize: 20,
                                          height: 1.1,
                                          color: AppColors.ivory,
                                        ),
                                      ),
                                      if (f.label.isNotEmpty)
                                        Text(
                                          f.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.22),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: PrimaryButton(
                  label: 'Lưu ảnh thiệp',
                  icon: Icons.download_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.label,
    required this.accent,
    required this.onTap,
    this.selected = false,
    this.icon,
  });

  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? accent.withValues(alpha: 0.16) : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? accent : AppColors.ivory.withValues(alpha: 0.14),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15, color: selected ? accent : AppColors.ivory),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? accent : AppColors.ivory,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
