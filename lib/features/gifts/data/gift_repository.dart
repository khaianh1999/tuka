// ============================================================================
// GiftRepository – tải quà, mở link qua Cloud Function đếm lượt bấm
// ----------------------------------------------------------------------------
// Bấm một món quà:
//   1. Ghi sự kiện Analytics `gift_click` (giftId, partner, sponsored).
//   2. Mở `<GIFT_REDIRECT_BASE_URL>/<giftId>` – Cloud Function cộng 1 vào
//      giftStats/{giftId} rồi chuyển hướng 302 sang link sàn.
//   3. Nếu chưa cấu hình URL function (dev) -> mở thẳng link gốc.
// Số liệu giftStats là căn cứ chào bán vị trí tài trợ cho shop mùa sau.
// ============================================================================

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/logging/app_logger.dart';
import '../../content/data/content_repository.dart';
import '../../occasions/occasion.dart';
import '../../remote_config/data/remote_config_repository.dart';
import '../domain/gift.dart';

final _log = AppLogger.tag('Gifts');

final giftsProvider = FutureProvider<List<Gift>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.gifts,
          Gift.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    // Chỉ quà của dịp đang chạy + quà quanh năm (không gắn occasion).
    final active = ref.watch(activeOccasionProvider)?.meta.id;
    return ref
        .watch(contentFilterProvider)
        .apply(all)
        .where((g) => forOccasion(g.meta.occasion, active))
        .toList();
  },
  name: 'giftsProvider',
);

final giftCategoriesProvider = FutureProvider<List<GiftCategory>>(
  (ref) async {
    final all = await ref.watch(contentRepositoryProvider).fetchAll(
          FirestorePaths.giftCategories,
          GiftCategory.fromDoc,
          contentVersion: ref.watch(contentVersionProvider),
        );
    return ref.watch(contentFilterProvider).apply(all);
  },
  name: 'giftCategoriesProvider',
);

/// Mở link quà. Trả về false nếu không mở được.
Future<bool> openGift(Gift g, {required String placement}) async {
  await FirebaseAnalytics.instance.logEvent(
    name: 'gift_click',
    parameters: {
      'gift_id': g.id,
      'partner': g.partner,
      'sponsored': g.isSponsored ? 1 : 0,
      'placement': placement,
    },
  );
  final base = AppConfig.instance.giftRedirectBaseUrl;
  final url = base.isEmpty ? g.link : '$base/${Uri.encodeComponent(g.id)}';
  _log.i('Mở quà ${g.id} ($placement) -> $url');
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok) _log.e('Không mở được link quà ${g.id}');
  return ok;
}
