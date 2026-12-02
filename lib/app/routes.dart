// ============================================================================
// Routes – tên đường dẫn của mọi màn hình (khớp số màn trong bản thiết kế)
// ----------------------------------------------------------------------------
// Chỉ khai báo chuỗi path ở đây; điều hướng dùng `context.push(Routes.x)`.
// ============================================================================

abstract final class Routes {
  static const onboarding = '/onboarding'; // màn 6
  static const photoPermission = '/permission'; // màn 8
  static const home = '/'; // màn 1 + tab Mẫu (11), Video (12), Quà (13)

  // Luồng video
  static const templateDetail = '/template'; // màn 7, + /:id
  static const pickPhotos = '/video/photos'; // màn 2
  static const compose = '/video/compose'; // màn 9: chữ và nhạc
  static const rendering = '/video/render'; // màn 10
  static const preview = '/video/preview'; // màn 3: xem trước và xuất
  static const share = '/share'; // màn 4

  // Thiệp chúc Tết
  static const cardGallery = '/cards'; // màn 16
  static const cardEditor = '/cards/edit'; // màn 17, + /:id

  // Khác
  static const paywall = '/vip'; // màn 14
  static const settings = '/settings'; // màn 15
  static const debug = '/debug'; // chỉ bản dev
  static const privacy = '/legal/privacy';
  static const terms = '/legal/terms';

  static String templateDetailOf(String id) => '$templateDetail/$id';
  static String cardEditorOf(String id) => '$cardEditor/$id';
}
