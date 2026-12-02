// ============================================================================
// VideoCatalog – provider danh sách mẫu video và nhạc (đã lọc theo quy tắc)
// ----------------------------------------------------------------------------
// Tự tải lại khi `config/app.contentVersion` đổi (watch contentVersionProvider).
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../content/data/content_repository.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../domain/video_models.dart';

final videoTemplatesProvider = FutureProvider<List<VideoTemplate>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.videoTemplates,
          VideoTemplate.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'videoTemplatesProvider',
);

final videoTemplateByIdProvider = Provider.family<VideoTemplate?, String>(
  (ref, id) {
    final list = ref.watch(videoTemplatesProvider).valueOrNull ?? const [];
    for (final t in list) {
      if (t.id == id) return t;
    }
    return null;
  },
  name: 'videoTemplateByIdProvider',
);

final musicTracksProvider = FutureProvider<List<MusicTrack>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.musicTracks,
          MusicTrack.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'musicTracksProvider',
);
