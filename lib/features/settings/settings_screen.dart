// ============================================================================
// Màn 15 – Cài đặt
// ----------------------------------------------------------------------------
// - Trạng thái VIP + nút nâng cấp.
// - "Có bản mới" khi phiên bản app < config/app.softUpdate.latestVersion
//   (cập nhật KHÔNG bắt buộc; bắt buộc thì UpdateGate đã chặn toàn màn).
// - Nhóm Ứng dụng / Quyền riêng tư / Hỗ trợ: chỉ hiện những dòng app thật sự
//   hỗ trợ (chất lượng xuất từ AppConfig, quyền ảnh đọc từ photo_manager).
// - Phiên bản đang chạy; nhấn 7 lần vào dòng phiên bản ở bản dev -> Debug Panel.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/config/app_config.dart';
import '../../core/platform/app_info.dart';
import '../photo_picker/data/photo_library_service.dart';
import '../premium/data/purchase_service.dart';
import '../remote_config/data/remote_config_repository.dart';
import '../update_gate/application/store_updater.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  int _versionTaps = 0;
  PermissionState? _photoPermission;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPhotoPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Người dùng có thể đổi quyền trong Cài đặt hệ thống rồi quay lại.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadPhotoPermission();
  }

  Future<void> _loadPhotoPermission() async {
    try {
      final s = await PhotoManager.getPermissionState(
        requestOption: kPhotoPermissionOption,
      );
      if (mounted) setState(() => _photoPermission = s);
    } catch (_) {
      // Nền tảng không hỗ trợ: giữ null, dòng hiện "—".
    }
  }

  String get _photoPermissionLabel => switch (_photoPermission) {
        PermissionState.authorized => 'Toàn bộ',
        PermissionState.limited => 'Một số ảnh',
        PermissionState.denied || PermissionState.restricted => 'Chưa cho phép',
        PermissionState.notDetermined => 'Chưa hỏi',
        null => '—',
      };

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(appInfoProvider);
    final remote = ref.watch(remoteConfigProvider);
    final ent = ref.watch(purchaseProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final cfg = AppConfig.instance;
    final exportP = cfg.videoWidth < cfg.videoHeight ? cfg.videoWidth : cfg.videoHeight;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            // Tiêu đề
            Row(
              children: [
                Transform.translate(
                  offset: const Offset(-10, 0),
                  child: IconButton(
                    tooltip: 'Quay lại',
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
                    color: AppColors.ivory,
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go(Routes.home),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text('Cài đặt', style: AppTheme.display(30)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _VipCard(
              accent: accent,
              isVip: ent.isActive,
              expiresAt: ent.expiresAt,
              onUpgrade: () => context.push(Routes.paywall),
            ),

            if (remote.hasSoftUpdate(info)) ...[
              const SizedBox(height: 16),
              _UpdateCard(
                accent: accent,
                latest: '${remote.latestVersion}',
                current: '${info.version}',
                onUpdate: () => ref.read(storeUpdaterProvider).startUpdate(),
              ),
            ],

            const SizedBox(height: 16),
            _Section(
              title: 'ỨNG DỤNG',
              rows: [
                _Row(label: 'Chất lượng xuất', value: '${exportP}p'),
              ],
            ),

            const SizedBox(height: 16),
            _Section(
              title: 'QUYỀN RIÊNG TƯ',
              rows: [
                _Row(
                  label: 'Quyền truy cập ảnh',
                  value: _photoPermissionLabel,
                  onTap: () => PhotoManager.openSetting(),
                ),
                const _Row(label: 'Dữ liệu của bạn', value: 'Không rời máy'),
                _Row(
                  label: 'Chính sách quyền riêng tư',
                  onTap: () => context.push(Routes.privacy),
                ),
              ],
            ),

            const SizedBox(height: 16),
            _Section(
              title: 'HỖ TRỢ',
              rows: [
                _Row(
                  label: 'Khôi phục giao dịch',
                  onTap: () => ref.read(purchaseProvider.notifier).restore(),
                ),
                _Row(
                  label: 'Điều khoản sử dụng',
                  onTap: () => context.push(Routes.terms),
                ),
                _Row(
                  label: 'Phiên bản',
                  value: '${info.version} (${info.buildNumber})',
                  onTap: () {
                    if (!AppConfig.instance.enableDebugPanel) return;
                    if (++_versionTaps >= 7) {
                      _versionTaps = 0;
                      context.push(Routes.debug);
                    }
                  },
                  showChevron: false,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ trạng thái gói: miễn phí (có nút Nâng cấp) hoặc VIP (ngày hết hạn).
class _VipCard extends StatelessWidget {
  const _VipCard({
    required this.accent,
    required this.isVip,
    required this.expiresAt,
    required this.onUpgrade,
  });

  final Color accent;
  final bool isVip;
  final DateTime? expiresAt;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final title = isVip ? 'Đang dùng VIP' : 'Bản miễn phí';
    final sub = isVip
        ? 'Hết hạn: ${expiresAt?.toLocal().toString().split(' ').first ?? 'không'}'
        : 'Nâng cấp để xuất HD, không watermark';

    final card = Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        gradient: LinearGradient(
          colors: [
            AppColors.lacquer.withValues(alpha: 0.92),
            Color.alphaBlend(accent.withValues(alpha: 0.18), AppColors.surface),
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: AppTheme.display(19)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          if (!isVip) ...[
            const SizedBox(width: 12),
            ExcludeSemantics(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Nâng cấp',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onGold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (isVip) return card;
    // Cả thẻ là vùng chạm (như bản thiết kế), nhãn đọc cho trình đọc màn hình.
    return Semantics(
      button: true,
      label: '$title. $sub. Nâng cấp',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onUpgrade,
          child: card,
        ),
      ),
    );
  }
}

/// Thẻ "Có bản mới" (cập nhật không bắt buộc).
class _UpdateCard extends StatelessWidget {
  const _UpdateCard({
    required this.accent,
    required this.latest,
    required this.current,
    required this.onUpdate,
  });

  final Color accent;
  final String latest;
  final String current;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.12),
            ),
            child: Icon(Icons.download_rounded, size: 19, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Có bản $latest',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'MỚI',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onGold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Đang dùng $current',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: onUpdate,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.6)),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              child: const Text('Cập nhật'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nhóm dòng có tiêu đề chữ hoa giãn cách, nền thẻ bo 18.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.12 * 12,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.ivory.withValues(alpha: 0.06),
                    ),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Một dòng cài đặt: nhãn trái, giá trị phụ + mũi tên phải (khi chạm được).
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    this.value,
    this.onTap,
    this.showChevron = true,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            if (value != null) ...[
              const SizedBox(width: 12),
              Text(value!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
            ],
            if (onTap != null && showChevron) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDisabled),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: content);
    return Semantics(button: true, child: InkWell(onTap: onTap, child: content));
  }
}
