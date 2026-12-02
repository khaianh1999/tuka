// ============================================================================
// SoftUpdatePolicy – quy tắc nhắc cập nhật không bắt buộc tối đa 3 ngày/lần
// ============================================================================

abstract final class SoftUpdatePolicy {
  static const cooldown = Duration(days: 3);

  static bool shouldPrompt({
    required bool hasSoftUpdate,
    required DateTime? lastPromptAt,
    required DateTime now,
  }) {
    if (!hasSoftUpdate) return false;
    if (lastPromptAt == null) return true;
    return now.difference(lastPromptAt) >= cooldown;
  }
}
