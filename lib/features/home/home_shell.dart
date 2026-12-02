// ============================================================================
// HomeShell – khung 4 tab với thanh tab nổi kính mờ
//   0 Trang chủ (màn 1) · 1 Mẫu (màn 11) · 2 Video (màn 12) · 3 Quà (màn 13)
// Dùng IndexedStack để giữ trạng thái cuộn của từng tab.
// Tab Quà tự ẩn khi config/app.features.giftShop = false.
// ============================================================================

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../gifts/presentation/gift_shop_screen.dart';
import '../remote_config/data/remote_config_repository.dart';
import '../remote_config/domain/remote_app_config.dart';
import 'home_tab.dart';
import 'my_videos_tab.dart';
import 'templates_tab.dart';

/// Tab đang mở; màn khác đổi giá trị này để chuyển tab (vd "Tất cả" -> tab Mẫu).
final homeTabIndexProvider = StateProvider<int>((ref) => 0, name: 'homeTabIndex');

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final giftsOn = ref.watch(featureOnProvider(FeatureKeys.giftShop));
    final tabs = <_Tab>[
      const _Tab('Trang chủ', Icons.home_outlined, HomeTab()),
      const _Tab('Mẫu', Icons.dashboard_outlined, TemplatesTab()),
      const _Tab('Video', Icons.video_library_outlined, MyVideosTab()),
      if (giftsOn) const _Tab('Quà', Icons.card_giftcard_outlined, GiftShopScreen()),
    ];
    final index = ref.watch(homeTabIndexProvider).clamp(0, tabs.length - 1);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: _TabButton(
                        tab: tabs[i],
                        selected: i == index,
                        onTap: () => ref.read(homeTabIndexProvider.notifier).state = i,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.page);
  final String label;
  final IconData icon;
  final Widget page;
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.tab, required this.selected, required this.onTap});

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final color = selected ? accent : AppColors.textMuted;
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.14) : null,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tab.icon, color: color, size: 22),
              Text(tab.label,
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
