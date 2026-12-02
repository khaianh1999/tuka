// ============================================================================
// Màn 2 – Chọn ảnh
// ----------------------------------------------------------------------------
// - Tải ảnh theo tháng, tự chọn sẵn ảnh gợi ý lần đầu vào màn.
// - Chạm ảnh để bỏ/thêm; số trên ảnh = thứ tự xuất hiện trong video.
// - Thẻ nổi phía dưới: dải ảnh đã chọn + số lượng + nút Tiếp tục
//   (khóa khi chưa đủ).
// ============================================================================

import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../video/application/video_draft.dart';
import '../data/photo_library_service.dart';

class PhotoPickerScreen extends ConsumerStatefulWidget {
  const PhotoPickerScreen({super.key});

  @override
  ConsumerState<PhotoPickerScreen> createState() => _PhotoPickerScreenState();
}

class _PhotoPickerScreenState extends ConsumerState<PhotoPickerScreen> {
  bool _suggested = false;

  /// Lần đầu có dữ liệu ảnh: chọn sẵn ảnh gợi ý (không ghi đè nếu đã chọn).
  void _autoSuggest(List<MonthGroup> groups) {
    if (_suggested) return;
    _suggested = true;
    final draft = ref.read(videoDraftProvider);
    if (draft.photos.isNotEmpty || draft.template == null) return;
    final target = ((draft.template!.minPhotos + draft.template!.maxPhotos) / 2).round();
    final picked = ref.read(photoLibraryServiceProvider).suggest(groups, target);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(videoDraftProvider.notifier).setPhotos(picked),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(photoGroupsProvider);
    final draft = ref.watch(videoDraftProvider);
    final t = draft.template;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const _StepHeader(step: 2, total: 3),
                Expanded(
                  child: AsyncValueView<List<MonthGroup>>(
                    value: groups,
                    tag: 'PhotoPicker',
                    onRetry: () => ref.invalidate(photoGroupsProvider),
                    data: (list) {
                      _autoSuggest(list);
                      return CustomScrollView(
                        slivers: [
                          const SliverPadding(
                            padding: EdgeInsets.fromLTRB(20, 14, 20, 16),
                            sliver: SliverToBoxAdapter(child: _Intro()),
                          ),
                          for (var gi = 0; gi < list.length; gi++) ...[
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(20, gi == 0 ? 10 : 18, 20, 10),
                              sliver: SliverToBoxAdapter(
                                child: _GroupHeader(
                                  label: list[gi].label,
                                  count: list[gi].assets.length,
                                ),
                              ),
                            ),
                            SliverGrid.builder(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 2,
                                crossAxisSpacing: 2,
                              ),
                              itemCount: list[gi].assets.length,
                              itemBuilder: (_, i) {
                                final a = list[gi].assets[i];
                                return _PhotoTile(
                                  asset: a,
                                  number: i + 1,
                                  order: draft.photos.indexWhere((p) => p.id == a.id),
                                  onTap: () =>
                                      ref.read(videoDraftProvider.notifier).togglePhoto(a),
                                );
                              },
                            ),
                          ],
                          // Chừa chỗ cho thẻ nổi phía dưới.
                          SliverToBoxAdapter(child: SizedBox(height: 190 + bottomInset)),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (groups.hasValue)
            Positioned(
              left: 12,
              right: 12,
              bottom: 24 + bottomInset,
              child: _SelectionBar(
                photos: draft.photos,
                hint: t == null ? null : 'Mẫu ${t.name} dùng ${t.minPhotos}–${t.maxPhotos} ảnh',
                onContinue:
                    draft.hasEnoughPhotos ? () => context.push(Routes.compose) : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// Hàng trên cùng: nút quay lại + thanh 3 bước + "2/3".
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            tooltip: 'Quay lại',
            icon: const Icon(Icons.chevron_left_rounded, size: 28, color: AppColors.ivory),
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
            padding: EdgeInsets.zero,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              label: 'Bước $step trên $total',
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: i < step
                              ? accent
                              : AppColors.ivory.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          ExcludeSemantics(
            child: Text(
              '$step/$total',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Chọn khoảnh khắc', style: AppTheme.display(30)),
          const SizedBox(height: 6),
          const Text(
            'Đã chọn sẵn những ảnh đẹp nhất năm. Chạm để bỏ hoặc thêm, '
            'số trên ảnh là thứ tự xuất hiện.',
            style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.textMuted),
          ),
        ],
      );
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ivory,
              ),
            ),
          ),
          Text(
            '$count ảnh',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.asset,
    required this.number,
    required this.order,
    required this.onTap,
  });

  final AssetEntity asset;

  /// Số thứ tự của ảnh trong nhóm (cho trình đọc màn hình).
  final int number;

  /// -1 = chưa chọn; >= 0 = thứ tự trong video.
  final int order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = order >= 0;
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? 'Ảnh $number, đã chọn, thứ tự ${order + 1}'
          : 'Ảnh $number, chưa chọn',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ColoredBox(
          color: AppColors.surfaceHigh,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: selected ? 1 : 0.55,
                child: AssetEntityImage(
                  asset,
                  isOriginal: false,
                  thumbnailSize: const ThumbnailSize.square(240),
                  fit: BoxFit.cover,
                ),
              ),
              if (selected)
                DecoratedBox(
                  decoration: BoxDecoration(border: Border.all(color: accent, width: 2)),
                ),
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent : AppColors.lacquer.withValues(alpha: 0.25),
                    border: selected
                        ? null
                        : Border.all(
                            color: AppColors.ivory.withValues(alpha: 0.85),
                            width: 1.5,
                          ),
                  ),
                  child: selected
                      ? Text(
                          '${order + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onGold,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thẻ kính mờ nổi phía dưới: dải ảnh đã chọn, số lượng, nút Tiếp tục.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.photos, required this.hint, required this.onContinue});

  final List<AssetEntity> photos;
  final String? hint;
  final VoidCallback? onContinue;

  static const _stripMax = 6;

  @override
  Widget build(BuildContext context) {
    final more = photos.length - _stripMax;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x73000000), blurRadius: 40, offset: Offset(0, 20)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            decoration: BoxDecoration(
              color: const Color(0xD124120E), // rgba(36,18,14,0.82)
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.ivory.withValues(alpha: 0.10)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (photos.isNotEmpty) ...[
                  ExcludeSemantics(
                    child: SizedBox(
                      height: 36,
                      child: Row(
                        children: [
                          for (final p in photos.take(_stripMax)) ...[
                            _StripThumb(asset: p),
                            const SizedBox(width: 6),
                          ],
                          if (more > 0)
                            Container(
                              height: 36,
                              constraints: const BoxConstraints(minWidth: 36),
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.ivory.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                '+$more',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ivory,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${photos.length} ảnh đã chọn',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ivory,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (hint != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              hint!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _ContinueButton(onPressed: onContinue),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StripThumb extends StatelessWidget {
  const _StripThumb({required this.asset});

  final AssetEntity asset;

  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.ivory.withValues(alpha: 0.18)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AssetEntityImage(
            asset,
            isOriginal: false,
            thumbnailSize: const ThumbnailSize.square(120),
            fit: BoxFit.cover,
          ),
        ),
      );
}

/// Nút "Tiếp tục" gọn (cao 52) đặt cạnh số ảnh, theo thiết kế.
class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: AppColors.onGold,
          disabledBackgroundColor: accent.withValues(alpha: 0.5),
          disabledForegroundColor: AppColors.onGold.withValues(alpha: 0.7),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Tiếp tục'),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}
