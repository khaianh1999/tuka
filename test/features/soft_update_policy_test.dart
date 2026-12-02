import 'package:flutter_test/flutter_test.dart';
import 'package:tuka/features/update_gate/domain/soft_update_policy.dart';

void main() {
  final now = DateTime(2026, 12, 10, 12, 0);

  test('không nhắc khi không có bản mới', () {
    expect(
      SoftUpdatePolicy.shouldPrompt(
        hasSoftUpdate: false,
        lastPromptAt: null,
        now: now,
      ),
      isFalse,
    );
  });

  test('nhắc ngay lần đầu khi có bản mới', () {
    expect(
      SoftUpdatePolicy.shouldPrompt(
        hasSoftUpdate: true,
        lastPromptAt: null,
        now: now,
      ),
      isTrue,
    );
  });

  test('không nhắc lại trong vòng 3 ngày', () {
    expect(
      SoftUpdatePolicy.shouldPrompt(
        hasSoftUpdate: true,
        lastPromptAt: now.subtract(const Duration(days: 2, hours: 23)),
        now: now,
      ),
      isFalse,
    );
  });

  test('nhắc lại sau đủ 3 ngày', () {
    expect(
      SoftUpdatePolicy.shouldPrompt(
        hasSoftUpdate: true,
        lastPromptAt: now.subtract(const Duration(days: 3)),
        now: now,
      ),
      isTrue,
    );
  });
}
