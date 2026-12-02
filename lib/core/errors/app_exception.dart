// ============================================================================
// AppException – lỗi nghiệp vụ có thông điệp thân thiện cho người dùng
// ----------------------------------------------------------------------------
// Quy ước:
//   - Lớp data bắt lỗi kỹ thuật (FirebaseException, PlatformException...) rồi
//     ném AppException với [userMessage] tiếng Việt + [cause] gốc để log.
//   - UI chỉ hiển thị userMessage, không bao giờ hiện stack trace.
// ============================================================================

class AppException implements Exception {
  const AppException(this.code, this.userMessage, {this.cause, this.stack});

  /// Mã ngắn để lọc log/Crashlytics, vd 'render_failed', 'photo_denied'.
  final String code;

  /// Câu hiển thị cho người dùng.
  final String userMessage;

  final Object? cause;
  final StackTrace? stack;

  @override
  String toString() => 'AppException($code): $userMessage | cause: $cause';
}

/// Các mã lỗi dùng chung.
abstract final class ErrorCodes {
  static const network = 'network';
  static const photoDenied = 'photo_denied';
  static const renderFailed = 'render_failed';
  static const exportFailed = 'export_failed';
  static const purchaseFailed = 'purchase_failed';
  static const adNotReady = 'ad_not_ready';
  static const contentParse = 'content_parse';
  static const fontLoad = 'font_load';
}
