// ============================================================================
// StorageImage – hiển thị ảnh lưu trong Firebase Storage theo ĐƯỜNG DẪN
// ----------------------------------------------------------------------------
// Firestore chỉ lưu đường dẫn (vd "gifts/hop-qua-do.webp"). Widget này:
//   1. Đổi đường dẫn -> download URL (cache trong bộ nhớ theo phiên).
//   2. Hiển thị bằng CachedNetworkImage (cache ra đĩa, lần sau không tải lại).
// Chấp nhận luôn URL đầy đủ (https://...) để admin linh hoạt khi nhập liệu.
// ============================================================================

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../logging/app_logger.dart';

final _log = AppLogger.tag('StorageImage');

/// Đường dẫn Storage -> URL tải. Tự cache theo tham số (family).
final storageUrlProvider = FutureProvider.family<String, String>(
  (ref, path) async {
    if (path.startsWith('http')) return path;
    try {
      return await FirebaseStorage.instance.ref(path).getDownloadURL();
    } catch (e, s) {
      _log.e('Không lấy được URL cho "$path"', e, s);
      rethrow;
    }
  },
  name: 'storageUrlProvider',
);

class StorageImage extends ConsumerWidget {
  const StorageImage(
    this.path, {
    super.key,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String path;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (path.isEmpty) return const ColoredBox(color: AppColors.surface);
    final url = ref.watch(storageUrlProvider(path));
    return url.when(
      data: (u) => CachedNetworkImage(
        imageUrl: u,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (_, __) => const ColoredBox(color: AppColors.surface),
        errorWidget: (_, __, ___) => const ColoredBox(
          color: AppColors.surface,
          child: Icon(Icons.broken_image_outlined, color: AppColors.textDisabled),
        ),
      ),
      loading: () => const ColoredBox(color: AppColors.surface),
      error: (_, __) => const ColoredBox(
        color: AppColors.surface,
        child: Icon(Icons.broken_image_outlined, color: AppColors.textDisabled),
      ),
    );
  }
}
