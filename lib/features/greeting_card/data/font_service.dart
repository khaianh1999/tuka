// ============================================================================
// FontService – tải font thư pháp từ Firebase Storage và nạp vào Flutter
// ----------------------------------------------------------------------------
// - Font không đóng gói trong app (giảm dung lượng, thêm font không cần update).
// - Lần đầu: tải file .ttf về thư mục hỗ trợ của app, nạp bằng FontLoader.
// - Lần sau: đọc file đã lưu, không tải lại.
// - Mỗi family chỉ nạp MỘT lần trong một phiên (Flutter không cho nạp lại).
// - Lỗi tải font -> giữ font mặc định, log lỗi, không chặn người dùng.
// ============================================================================

import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/greeting_models.dart';
import 'greeting_repository.dart';

class FontService {
  final _log = AppLogger.tag('Fonts');
  final _loaded = <String>{};
  final _inFlight = <String, Future<void>>{};

  bool isLoaded(String family) => _loaded.contains(family);

  /// Nạp font nếu chưa có. An toàn khi gọi nhiều lần cùng lúc.
  Future<void> ensureLoaded(FontAsset font) {
    if (font.file.isEmpty || _loaded.contains(font.family)) return Future.value();
    return _inFlight.putIfAbsent(font.family, () => _load(font));
  }

  Future<void> _load(FontAsset font) async {
    final sw = Stopwatch()..start();
    try {
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}/fonts/${font.file.split('/').last}');
      if (!file.existsSync()) {
        await file.parent.create(recursive: true);
        await FirebaseStorage.instance.ref(font.file).writeToFile(file);
        _log.d('Tải font ${font.family} (${file.lengthSync()} bytes)');
      }
      final bytes = await file.readAsBytes();
      final loader = FontLoader(font.family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      _loaded.add(font.family);
      _log.i('Đã nạp font ${font.family} trong ${sw.elapsedMilliseconds}ms');
    } catch (e, s) {
      _log.e('Không nạp được font ${font.family}', e, s);
      throw AppException(
        ErrorCodes.fontLoad,
        'Chưa tải được font này, bạn kiểm tra mạng nhé.',
        cause: e,
        stack: s,
      );
    } finally {
      _inFlight.remove(font.family);
    }
  }
}

final fontServiceProvider = Provider<FontService>(
  (ref) => FontService(),
  name: 'fontServiceProvider',
);

/// Nạp tất cả font thư pháp (bỏ qua font lỗi). Trả về các family đã sẵn sàng.
/// Màn Chọn thiệp và Sửa thiệp watch provider này để vẽ lại khi font về.
final cardFontsReadyProvider = FutureProvider<Set<String>>(
  (ref) async {
    final fonts = await ref.watch(cardFontsProvider.future);
    final svc = ref.watch(fontServiceProvider);
    await Future.wait([
      for (final f in fonts)
        svc.ensureLoaded(f).catchError((Object _) {}), // lỗi đã log trong service
    ]);
    return {for (final f in fonts) if (f.file.isEmpty || svc.isLoaded(f.family)) f.family};
  },
  name: 'cardFontsReadyProvider',
);
