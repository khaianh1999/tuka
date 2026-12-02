// ============================================================================
// Màn 6 – Giới thiệu lần đầu
// 3 lợi ích chính; "Bắt đầu" -> màn xin quyền ảnh; "Bỏ qua" -> trang chủ.
// Lưu cờ onboarding_done để router không đưa về đây nữa.
// Ảnh hero trong bản thiết kế là ảnh minh hoạ; app chưa có asset nên dùng
// quầng sáng vàng phía trên thay thế.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/tuka_wordmark.dart';
import '../content/data/content_repository.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _finish(WidgetRef ref) =>
      ref.read(sharedPrefsProvider).setBool(kOnboardingDoneKey, true);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;

    Widget point(IconData icon, String title, String sub) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, size: 19, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ivory,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      sub,
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      body: Stack(
        children: [
          // Quầng sáng thay cho ảnh hero (chưa có asset ảnh minh hoạ).
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 460,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.2),
                  radius: 0.9,
                  colors: [accent.withValues(alpha: 0.16), accent.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const TukaWordmark(),
                      const Spacer(),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.ivory,
                          minimumSize: const Size(44, 44),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () async {
                          await _finish(ref);
                          if (context.mounted) context.go(Routes.home);
                        },
                        child: const Text('Bỏ qua'),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(width: 24, height: 1, color: accent),
                      const SizedBox(width: 10),
                      Text(
                        'CHÀO MỪNG',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.18 * 12,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        style: AppTheme.display(33),
                        children: [
                          const TextSpan(text: 'Mỗi dịp lễ, một '),
                          TextSpan(
                            text: 'thước phim',
                            style: TextStyle(fontStyle: FontStyle.italic, color: accent),
                          ),
                          const TextSpan(text: ' của nhà mình.'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  point(Icons.timer_outlined, 'Một phút là xong',
                      'App tự chọn ảnh đẹp, bạn chỉ cần chạm'),
                  point(Icons.lock_outline_rounded, 'Ảnh không rời khỏi máy',
                      'Video được dựng ngay trên điện thoại'),
                  point(Icons.calendar_month_outlined, 'Mẫu cho từng dịp lễ Việt',
                      'Tết, Trung thu, 8/3, tốt nghiệp, sinh nhật…'),
                  const SizedBox(height: 22),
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
                      label: 'Bắt đầu',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () async {
                        await _finish(ref);
                        if (context.mounted) context.go(Routes.photoPermission);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
