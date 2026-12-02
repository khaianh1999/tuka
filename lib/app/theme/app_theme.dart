// ============================================================================
// AppTheme – ThemeData của TuKA
// ----------------------------------------------------------------------------
// - Toàn bộ chữ giao diện: BeVietnamPro (tiêu đề đậm 600, chữ nhấn nghiêng có
//   file italic thật, không nghiêng giả).
// - NotoSerifDisplay chỉ còn dùng cho logo chữ TuKA (nhận diện thương hiệu) và
//   font "Trang trọng" trong thiệp.
// - Đổi font tiêu đề: sửa [display] là đủ, mọi màn dùng hàm này.
// - [accent] = màu nhấn của dịp lễ đang chạy (từ Firestore), mặc định vàng kim.
// ============================================================================

import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  /// Font logo (có chân). Không dùng cho chữ giao diện.
  static const brandSerif = 'NotoSerifDisplay';
  static const sans = 'BeVietnamPro';

  /// Chữ tiêu đề: Be Vietnam Pro SemiBold, khít chữ nhẹ.
  static TextStyle display(double size, {FontStyle? style, Color? color}) =>
      TextStyle(
        fontFamily: sans,
        fontSize: size,
        height: 1.15,
        letterSpacing: -0.025 * size,
        fontWeight: FontWeight.w600,
        fontStyle: style,
        color: color ?? AppColors.ivory,
      );

  static ThemeData dark({
    Color accent = AppColors.gold,
    Color background = AppColors.lacquer,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: accent,
      onPrimary: AppColors.onGold,
      surface: background,
      onSurface: AppColors.ivory,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: sans,
      textTheme: TextTheme(
        displaySmall: display(36),
        headlineMedium: display(30),
        headlineSmall: display(22),
        titleMedium: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.ivory,
        ),
        bodyLarge: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.ivory),
        bodyMedium: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.ivory),
        bodySmall: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        labelSmall: TextStyle(
          fontSize: 12,
          letterSpacing: 2,
          fontWeight: FontWeight.w600,
          color: accent,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.45)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.45)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: TextStyle(color: AppColors.ivory),
      ),
    );
  }
}
