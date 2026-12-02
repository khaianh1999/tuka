// ============================================================================
// Màn 13 – Gian hàng quà (tab "Quà")
// Lọc theo danh mục người nhận; mục "Tất cả" mặc định. Toàn bộ dữ liệu, ảnh,
// thứ tự, thời gian hiển thị đều điều khiển từ Firestore.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../occasions/occasion.dart';
import '../data/gift_repository.dart';
import '../domain/gift.dart';
import 'gift_widgets.dart';

final _selectedCategoryProvider = StateProvider.autoDispose<String?>((ref) => null);

class GiftShopScreen extends ConsumerWidget {
  const GiftShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final cats = ref.watch(giftCategoriesProvider).valueOrNull ?? const [];
    final selected = ref.watch(_selectedCategoryProvider);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(giftsProvider.future),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('QUÀ THEO DỊP', style: text.labelSmall),
                    const SizedBox(height: 8),
                    Text(
                      ref.watch(activeOccasionProvider)?.giftTitle ??
                          'Quà gửi người thương',
                      style: text.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mua trên Shopee, TikTok Shop, Lazada. TuKA nhận hoa hồng '
                      'khi bạn mua qua liên kết.',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _CatChip(
                            label: 'Tất cả',
                            selected: selected == null,
                            onTap: () =>
                                ref.read(_selectedCategoryProvider.notifier).state = null,
                          ),
                          for (final c in cats)
                            _CatChip(
                              label: c.name,
                              selected: selected == c.id,
                              onTap: () =>
                                  ref.read(_selectedCategoryProvider.notifier).state = c.id,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
              sliver: SliverToBoxAdapter(
                child: AsyncValueView<List<Gift>>(
                  value: ref.watch(giftsProvider),
                  tag: 'GiftShop',
                  onRetry: () => ref.invalidate(giftsProvider),
                  data: (gifts) {
                    final shown = selected == null
                        ? gifts
                        : gifts.where((g) => g.categoryId == selected).toList();
                    if (shown.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('Chưa có quà trong mục này.',
                            style: TextStyle(color: AppColors.textMuted)),
                      );
                    }
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 18,
                        childAspectRatio: 0.66,
                      ),
                      itemCount: shown.length,
                      itemBuilder: (_, i) => GiftCard(gift: shown[i], placement: 'shop'),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatChip extends StatelessWidget {
  const _CatChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );
}
