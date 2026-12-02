// ============================================================================
// ForceUpdateScreen – màn "Cần cập nhật TuKA" (thiết kế màn 18)
// ----------------------------------------------------------------------------
// Không có nút đóng, không có điều hướng. Chỉ một nút "Cập nhật ngay".
// Nội dung title/message lấy từ Firestore để đổi câu chữ không cần build lại.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/tuka_wordmark.dart';
import '../application/store_updater.dart';

class ForceUpdateScreen extends ConsumerStatefulWidget {
  const ForceUpdateScreen({
    super.key,
    required this.title,
    required this.message,
    required this.currentVersion,
    required this.minVersion,
    this.storeUrl,
  });

  final String title;
  final String message;
  final String currentVersion;
  final String minVersion;
  final String? storeUrl;

  @override
  ConsumerState<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends ConsumerState<ForceUpdateScreen> {
  bool _busy = false;

  Future<void> _update() async {
    setState(() => _busy = true);
    await ref.read(storeUpdaterProvider).startUpdate(storeUrl: widget.storeUrl);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lacquer,
      body: Stack(
        children: [
          // Quầng sáng vàng phía trên (bản thiết kế dùng ảnh mờ; app chưa có asset).
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 420,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.gold.withValues(alpha: 0.10),
                    AppColors.lacquer,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      child: Column(
                        children: [
                          const TukaWordmark(size: 24),
                          const SizedBox(height: 52),
                          const _UpdateBadge(),
                          const SizedBox(height: 36),
                          Semantics(
                            header: true,
                            child: Text(
                              widget.title,
                              style: AppTheme.display(32),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 310),
                            child: Text(
                              widget.message,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.55,
                                color: AppColors.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 26),
                          _VersionRow(
                            current: widget.currentVersion,
                            minimum: widget.minVersion,
                          ),
                          const Spacer(),
                          const SizedBox(height: 24),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.gold.withValues(alpha: 0.25),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: PrimaryButton(
                              label: 'Cập nhật ngay',
                              loading: _busy,
                              onPressed: _busy ? null : _update,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_outline_rounded,
                                  size: 14, color: AppColors.textMuted),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Video và thiệp đã lưu vẫn còn nguyên trong máy',
                                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Huy hiệu mũi tên lên trong hai vòng tròn mảnh.
class _UpdateBadge extends StatelessWidget {
  const _UpdateBadge();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 168,
        height: 168,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.18)),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.32)),
                  ),
                ),
              ),
            ),
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.gold,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.35),
                    blurRadius: 60,
                  ),
                ],
              ),
              child: const Icon(Icons.arrow_upward_rounded, size: 38, color: AppColors.onGold),
            ),
          ],
        ),
      ),
    );
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({required this.current, required this.minimum});

  final String current;
  final String minimum;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, String value, {Color? color}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              children: [
                Text(label,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: color ?? AppColors.ivory,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    )),
              ],
            ),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            cell('Bản bạn đang dùng', current),
            const VerticalDivider(width: 1, thickness: 1, color: AppColors.hairline),
            cell('Bản tối thiểu', minimum, color: AppColors.gold),
          ],
        ),
      ),
    );
  }
}
