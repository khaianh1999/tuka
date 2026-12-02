// ============================================================================
// Màn 8 – Xin quyền ảnh (giải thích TRƯỚC khi hệ thống hỏi)
// Bấm "Cho phép" mới gọi hộp thoại hệ thống. Từ chối vẫn vào được app,
// tới lúc chọn ảnh sẽ được hỏi lại.
// "Chỉ chọn một số ảnh" cũng mở hộp thoại hệ thống: iOS 14+ / Android 14+
// cho người dùng chọn "Chọn ảnh" ngay trong đó (requestAccess chấp nhận cả
// quyền một phần).
// Ảnh minh hoạ trong bản thiết kế là ảnh mẫu; app chưa có asset nên vẽ
// các khung ảnh trống xếp chồng thay thế.
// ============================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';
import '../photo_picker/data/photo_library_service.dart';

class PhotoPermissionScreen extends ConsumerWidget {
  const PhotoPermissionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;

    Future<void> request() async {
      await ref.read(photoLibraryServiceProvider).requestAccess();
      if (context.mounted) context.go(Routes.home);
    }

    Widget check(String s) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            Icon(Icons.check_rounded, color: accent, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(s, style: const TextStyle(fontSize: 14))),
          ]),
        );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: const Offset(-10, 0),
                child: IconButton(
                  tooltip: 'Quay lại',
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
                  color: AppColors.ivory,
                  onPressed: () => context.go(Routes.onboarding),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: Center(child: _PhotoStackHero(accent: accent))),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    style: AppTheme.display(31),
                    children: [
                      const TextSpan(text: 'Ảnh của bạn '),
                      TextSpan(
                        text: 'ở lại',
                        style: TextStyle(fontStyle: FontStyle.italic, color: accent),
                      ),
                      const TextSpan(text: ' trên máy'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'TuKA cần xem thư viện ảnh để gợi ý những khoảnh khắc đẹp nhất năm.',
                style: TextStyle(fontSize: 14, height: 1.55, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              check('Không tải ảnh hay video lên máy chủ'),
              check('Không cần tạo tài khoản'),
              check('Đổi quyền trong Cài đặt bất cứ lúc nào'),
              const SizedBox(height: 12),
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
                child: PrimaryButton(label: 'Cho phép truy cập ảnh', onPressed: request),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: request,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ivory,
                    side: BorderSide(color: AppColors.ivory.withValues(alpha: 0.22)),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Chỉ chọn một số ảnh'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ba khung ảnh xếp chồng + huy hiệu ổ khoá, trong quầng sáng vàng.
class _PhotoStackHero extends StatelessWidget {
  const _PhotoStackHero({required this.accent});

  final Color accent;

  Widget _frame(double w, double h, double angleDeg, {bool front = false}) {
    return Transform.rotate(
      angle: angleDeg * math.pi / 180,
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceHigh, width: 3),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: front ? 0.22 : 0.12),
              AppColors.surface,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: front ? 0.6 : 0.5),
              blurRadius: front ? 40 : 30,
              offset: Offset(0, front ? 20 : 16),
            ),
          ],
        ),
        child: Icon(
          Icons.image_outlined,
          size: 32,
          color: AppColors.ivory.withValues(alpha: 0.25),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 300,
          height: 290,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [accent.withValues(alpha: 0.20), accent.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
              Positioned(left: 38, top: 52, child: _frame(132, 170, -10)),
              Positioned(left: 126, top: 46, child: _frame(132, 170, 8)),
              Positioned(left: 80, top: 68, child: _frame(140, 180, 0, front: true)),
              Positioned(
                left: 192,
                top: 214,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.5),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.lock_outline_rounded, size: 24, color: AppColors.onGold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
