// ============================================================================
// RemoteConfigRepository – nghe realtime document `config/app`
// ----------------------------------------------------------------------------
// - Dùng snapshots(): Firestore tự trả bản cache trước (nếu có), rồi bản
//   server, rồi mỗi lần document đổi.
// - Document chưa tồn tại / lỗi mạng: phát RemoteAppConfig.fallback để app
//   vẫn chạy (không chặn, mọi tính năng bật).
// - Log mỗi lần cấu hình đổi để dễ debug "tại sao máy này bị chặn".
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/remote_app_config.dart';

class RemoteConfigRepository {
  RemoteConfigRepository(this._db);

  final FirebaseFirestore _db;
  final _log = AppLogger.tag('RemoteConfig');

  Stream<RemoteAppConfig> watch() {
    return _db
        .doc(FirestorePaths.appConfigDoc)
        .snapshots()
        .map((snap) {
          final data = snap.data();
          if (data == null) {
            _log.w('Chưa có document ${FirestorePaths.appConfigDoc}, '
                'dùng cấu hình mặc định');
            return RemoteAppConfig.fallback;
          }
          final config = RemoteAppConfig.fromMap(
            data,
            fromCache: snap.metadata.isFromCache,
          );
          _log.i('Nhận cấu hình: $config');
          return config;
        })
        .handleError((Object e, StackTrace s) {
          _log.e('Không đọc được ${FirestorePaths.appConfigDoc}', e, s);
        });
  }
}

final remoteConfigRepositoryProvider = Provider<RemoteConfigRepository>(
  (ref) => RemoteConfigRepository(FirebaseFirestore.instance),
  name: 'remoteConfigRepositoryProvider',
);

/// Ghi đè cấu hình bắt buộc cập nhật từ Debug Panel (chỉ dùng khi test).
/// null = dùng giá trị thật từ Firestore.
final debugForceUpdateOverrideProvider = StateProvider<ForceUpdateConfig?>(
  (ref) => null,
  name: 'debugForceUpdateOverrideProvider',
);

/// Luồng cấu hình thô từ Firestore.
final _rawRemoteConfigProvider = StreamProvider<RemoteAppConfig>(
  (ref) => ref.watch(remoteConfigRepositoryProvider).watch(),
  name: 'rawRemoteConfigProvider',
);

/// Cấu hình đang áp dụng (đã cộng ghi đè debug). Luôn có giá trị:
/// đang tải hoặc lỗi thì trả [RemoteAppConfig.fallback].
final remoteConfigProvider = Provider<RemoteAppConfig>(
  (ref) {
    final raw =
        ref.watch(_rawRemoteConfigProvider).valueOrNull ?? RemoteAppConfig.fallback;
    final override = ref.watch(debugForceUpdateOverrideProvider);
    return override == null ? raw : raw.copyWith(forceUpdate: override);
  },
  name: 'remoteConfigProvider',
);

/// `ref.watch(featureOnProvider(FeatureKeys.giftShop))` -> true/false.
final featureOnProvider = Provider.family<bool, String>(
  (ref, key) => ref.watch(remoteConfigProvider).isFeatureOn(key),
  name: 'featureOnProvider',
);

/// Chỉ phát lại khi contentVersion đổi -> các provider nội dung watch cái này.
final contentVersionProvider = Provider<int>(
  (ref) => ref.watch(remoteConfigProvider.select((c) => c.contentVersion)),
  name: 'contentVersionProvider',
);
