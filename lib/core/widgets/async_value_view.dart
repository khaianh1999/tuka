// ============================================================================
// AsyncValueView – hiển thị thống nhất 3 trạng thái của AsyncValue
// ----------------------------------------------------------------------------
// loading -> vòng xoay; error -> thông báo thân thiện + nút thử lại (và log
// lỗi gốc); data -> builder. Dùng cho mọi danh sách tải từ Firestore.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../errors/app_exception.dart';
import '../logging/app_logger.dart';

class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.tag = 'AsyncView',
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, s) {
        AppLogger.tag(tag).e('Hiển thị lỗi cho người dùng', e, s);
        final msg = e is AppException
            ? e.userMessage
            : 'Không tải được dữ liệu. Kiểm tra mạng rồi thử lại.';
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(msg,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted)),
                if (onRetry != null) ...[
                  const SizedBox(height: 12),
                  TextButton(onPressed: onRetry, child: const Text('Thử lại')),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
