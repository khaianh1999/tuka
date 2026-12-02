// ============================================================================
// ContentRepository – tải một collection nội dung, có cache theo phiên bản
// ----------------------------------------------------------------------------
// Chiến lược giảm lượt đọc Firestore:
//   - Lưu `contentVersion` đã tải gần nhất cho từng collection
//     (SharedPreferences, khóa "content_version_<collection>").
//   - Nếu contentVersion hiện tại == đã tải: đọc từ CACHE offline của
//     Firestore (0 lượt đọc tính phí). Cache trống thì mới gọi server.
//   - Nếu khác: gọi SERVER, lưu lại số phiên bản mới.
//   - Lỗi mạng khi gọi server: lùi về cache, có log cảnh báo.
//
// Document parse lỗi được BỎ QUA (log lỗi kèm id) thay vì làm hỏng cả danh
// sách, để một bản ghi nhập sai không làm trắng màn hình.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/platform/app_info.dart';
import '../domain/content_filter.dart';

typedef FromDoc<T> = T Function(String id, Map<String, dynamic> data);

class ContentRepository {
  ContentRepository(this._db, this._prefs);

  final FirebaseFirestore _db;
  final SharedPreferences _prefs;
  final _log = AppLogger.tag('ContentRepo');

  String _key(String collection) => 'content_version_$collection';

  /// Tải toàn bộ document của [collection] (chưa lọc).
  Future<List<T>> fetchAll<T>(
    String collection,
    FromDoc<T> fromDoc, {
    required int contentVersion,
  }) async {
    final cachedVersion = _prefs.getInt(_key(collection));
    final useCache = cachedVersion == contentVersion && contentVersion > 0;
    final sw = Stopwatch()..start();

    QuerySnapshot<Map<String, dynamic>> snap;
    if (useCache) {
      snap = await _db
          .collection(collection)
          .get(const GetOptions(source: Source.cache));
      if (snap.docs.isEmpty) {
        _log.d('$collection: cache trống, gọi server');
        snap = await _fromServer(collection, contentVersion);
      }
    } else {
      snap = await _fromServer(collection, contentVersion);
    }

    final items = <T>[];
    for (final doc in snap.docs) {
      try {
        items.add(fromDoc(doc.id, doc.data()));
      } catch (e, s) {
        _log.e('$collection/${doc.id}: parse lỗi, bỏ qua', e, s);
      }
    }
    _log.i('$collection: ${items.length} mục '
        '(${snap.metadata.isFromCache ? "cache" : "server"}, '
        'v$contentVersion, ${sw.elapsedMilliseconds}ms)');
    return items;
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _fromServer(
    String collection,
    int contentVersion,
  ) async {
    try {
      final snap = await _db
          .collection(collection)
          .get(const GetOptions(source: Source.server));
      await _prefs.setInt(_key(collection), contentVersion);
      return snap;
    } on FirebaseException catch (e, s) {
      _log.w('$collection: lỗi server (${e.code}), dùng cache', e, s);
      return _db.collection(collection).get(const GetOptions(source: Source.cache));
    }
  }

  /// Xóa dấu phiên bản đã tải -> lần sau buộc gọi server (Debug Panel).
  Future<void> invalidateAll(Iterable<String> collections) async {
    for (final c in collections) {
      await _prefs.remove(_key(c));
    }
    _log.w('Đã xóa dấu cache của ${collections.length} collection');
  }
}

/// Override trong bootstrap bằng SharedPreferences thật.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider chưa được override'),
  name: 'sharedPrefsProvider',
);

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(
    FirebaseFirestore.instance,
    ref.watch(sharedPrefsProvider),
  ),
  name: 'contentRepositoryProvider',
);

/// Bộ lọc theo thời điểm hiện tại, nền tảng, phiên bản và loại bản build.
/// Ngày giả lập từ Debug Panel (chỉ bản dev). null = dùng giờ thật.
final debugNowOverrideProvider =
    StateProvider<DateTime?>((ref) => null, name: 'debugNowOverride');

/// "Bây giờ" dùng để chọn nội dung theo ngày và đếm ngược dịp lễ.
final appNowProvider = Provider<DateTime>(
  (ref) => ref.watch(debugNowOverrideProvider) ?? DateTime.now(),
  name: 'appNowProvider',
);

final contentFilterProvider = Provider<ContentFilter>(
  (ref) {
    final info = ref.watch(appInfoProvider);
    return ContentFilter(
      now: ref.watch(appNowProvider),
      platformKey: info.platformKey,
      appVersion: info.version,
      isTesterBuild: AppConfig.instance.isTesterBuild,
    );
  },
  name: 'contentFilterProvider',
);
