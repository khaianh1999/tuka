// ============================================================================
// BannerRepository – tải & lọc danh sách banner theo dịp và vị trí
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/firestore_paths.dart';
import '../../content/data/content_repository.dart';
import '../../occasions/occasion.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../domain/app_banner.dart';

final bannersProvider = FutureProvider<List<AppBanner>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.banners,
          AppBanner.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    final active = ref.watch(activeOccasionProvider)?.meta.id;
    return ref
        .watch(contentFilterProvider)
        .apply(all)
        .where((b) => forOccasion(b.meta.occasion, active))
        .toList();
  },
  name: 'bannersProvider',
);

final bannersByPlacementProvider = Provider.family<List<AppBanner>, String>(
  (ref, placement) {
    final all = ref.watch(bannersProvider).valueOrNull ?? const <AppBanner>[];
    return [for (final b in all) if (b.placement == placement) b];
  },
  name: 'bannersByPlacementProvider',
);
