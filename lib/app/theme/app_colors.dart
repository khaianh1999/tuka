// ============================================================================
// AppColors – bảng màu "sơn mài đêm" (khung app cố định quanh năm)
// ----------------------------------------------------------------------------
// Màu NHẤN theo dịp lễ (Tết đỏ son, Trung thu vàng trăng...) KHÔNG khai báo
// ở đây mà lấy từ Firestore `occasions/{id}.colors` -> OccasionTheme.
// Khi đổi một màu ở đây, cập nhật luôn bảng màu trong tài liệu thiết kế.
// ============================================================================

import 'package:flutter/material.dart';

abstract final class AppColors {
  // Nền
  static const lacquer = Color(0xFF120807); // nền chính
  static const surface = Color(0xFF1D0E0B); // thẻ, ô nhập
  static const surfaceHigh = Color(0xFF2A1612); // thanh tab kính mờ

  // Chữ
  static const ivory = Color(0xFFF7EDE2); // chữ chính
  static const textMuted = Color(0xFFCDB9A8); // chữ phụ
  static const textDisabled = Color(0xFF8F7B6C);

  // Nhấn mặc định (Tết)
  static const gold = Color(0xFFF2C45A);
  static const onGold = Color(0xFF1A0B06);
  static const red = Color(0xFFC8102E);
  static const blossom = Color(0xFFF7A1B5);

  // Viền mảnh
  static const hairline = Color(0x14F7EDE2); // ivory 8%
  static const goldLine = Color(0x38F2C45A); // gold 22%

  static const success = Color(0xFF8FD19E);
  static const danger = Color(0xFFFF8A80);
}
