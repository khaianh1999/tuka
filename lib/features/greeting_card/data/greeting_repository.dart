// ============================================================================
// Provider dữ liệu thiệp: mẫu, câu đối, font (đã lọc theo ContentFilter)
// Tự tải lại khi contentVersion đổi.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../content/data/content_repository.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../domain/greeting_models.dart';

final greetingTemplatesProvider = FutureProvider<List<GreetingTemplate>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.greetingTemplates,
          GreetingTemplate.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'greetingTemplatesProvider',
);

final greetingTemplateByIdProvider = Provider.family<GreetingTemplate?, String>(
  (ref, id) {
    for (final t in ref.watch(greetingTemplatesProvider).valueOrNull ?? const []) {
      if (t.id == id) return t;
    }
    return null;
  },
  name: 'greetingTemplateByIdProvider',
);

final coupletsProvider = FutureProvider<List<Couplet>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.couplets,
          Couplet.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'coupletsProvider',
);

final cardFontsProvider = FutureProvider<List<FontAsset>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.fonts,
          FontAsset.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'cardFontsProvider',
);

final wishSuggestionsProvider = FutureProvider<List<WishSuggestion>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.wishes,
          WishSuggestion.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'wishSuggestionsProvider',
);

/// Nội dung cùng dịp với mẫu thiệp; mục không gắn dịp dùng cho mọi thiệp.
bool sameOccasion(String? itemOccasion, String? templateOccasion) =>
    itemOccasion == null || itemOccasion.isEmpty || itemOccasion == templateOccasion;
