// ============================================================================
// HomeShell – khung 4 tab với thanh tab nổi kính mờ
//   0 Trang chủ (màn 1) · 1 Mẫu (màn 11) · 2 Video (màn 12) · 3 Quà (màn 13)
// Dùng IndexedStack để giữ trạng thái cuộn của từng tab.
// Tab Quà tự ẩn khi config/app.features.giftShop = false.
// Hiện gợi ý cập nhật mềm tối đa 3 ngày 1 lần nếu có bản mới (tài liệu mục 8).
// ============================================================================

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/platform/app_info.dart';
import '../../core/widgets/primary_button.dart';
import '../content/data/content_repository.dart';
import '../gifts/presentation/gift_shop_screen.dart';
import '../remote_config/data/remote_config_repository.dart';
import '../remote_config/domain/remote_app_config.dart';
import '../update_gate/application/store_updater.dart';
import '../update_gate/domain/soft_update_policy.dart';
import 'home_tab.dart';
import 'my_videos_tab.dart';
import 'templates_tab.dart';

/// Tab đang mở; màn khác đổi giá trị này để chuyển tab (vd "Tất cả" -> tab Mẫu).
final homeTabIndexProvider = StateProvider<int>((ref) => 0, name: 'homeTabIndex');

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  static const _softUpdatePromptKey = 'soft_update_last_prompt_ms';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowSoftUpdate());
  }

  Future<void> _maybeShowSoftUpdate() async {
    if (!mounted) return;
    final info = ref.read(appInfoProvider);
    final remote = ref.read(remoteConfigProvider);
    if (remote.forceUpdate.isBlocking(info)) return;

    final prefs = ref.read(sharedPrefsProvider);
    final lastMs = prefs.getInt(_softUpdatePromptKey);
    final lastAt =
        lastMs == null ? null : DateTime.fromMillisecondsSinceEpoch(lastMs);
    final now = DateTime.now();

    final should = SoftUpdatePolicy.shouldPrompt(
      hasSoftUpdate: remote.hasSoftUpdate(info),
      lastPromptAt: lastAt,
      now: now,
    );
    if (!should) return;

    await prefs.setInt(_softUpdatePromptKey, now.millisecondsSinceEpoch);
    if (!mounted) return;

    final latest = remote.latestVersion.toString();
    final accent = Theme.of(context).colorScheme.primary;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.system_update_rounded, color: accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Có bản TuKA $latest', style: AppTheme.display(20)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Bản mới đã sẵn sàng trên cửa hàng với nhiều mẫu và cải tiến mượt hơn. '
                'Bạn đang dùng ${info.version}.',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Cập nhật ngay',
                icon: Icons.download_rounded,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  unawaited(ref.read(storeUpdaterProvider).startUpdate());
                },
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: AppColors.textMuted,
                  ),
                  child: const Text('Để sau'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
