// ============================================================================
// FirestorePaths – tên collection/document và thư mục Storage
// ----------------------------------------------------------------------------
// Mọi chuỗi đường dẫn Firebase CHỈ được khai báo ở đây. Đổi tên collection
// thì sửa một chỗ, đồng thời sửa firebase/firestore.rules và docs/FIREBASE.md.
// ============================================================================

abstract final class FirestorePaths {
  /// Document điều khiển chung: phiên bản nội dung, bắt buộc cập nhật,
  /// công tắc tính năng. App nghe realtime document này.
  static const appConfigDoc = 'config/app';

  static const occasions = 'occasions';
  static const videoTemplates = 'videoTemplates';
  static const greetingTemplates = 'greetingTemplates';
  static const couplets = 'couplets';

  /// Lời chúc / chữ chính gợi ý trong màn Sửa thiệp.
  static const wishes = 'wishes';
  static const fonts = 'fonts';
  static const musicTracks = 'musicTracks';
  static const giftCategories = 'giftCategories';
  static const gifts = 'gifts';
  static const banners = 'banners';

  /// Danh sách collection nội dung (dùng cho Debug Panel: xóa cache, đếm).
  static const contentCollections = [
    occasions,
    videoTemplates,
    greetingTemplates,
    couplets,
    wishes,
    fonts,
    musicTracks,
    giftCategories,
    gifts,
    banners,
  ];
}

abstract final class StoragePaths {
  static const fonts = 'fonts';
  static const music = 'music';
  static const gifts = 'gifts';
  static const greetings = 'greetings';
  static const videoTemplates = 'videoTemplates';
  static const occasions = 'occasions';
}
