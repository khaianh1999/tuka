// ============================================================================
// FILE TẠM – sẽ bị THAY bằng file do FlutterFire CLI sinh ra.
// ----------------------------------------------------------------------------
//   flutterfire configure \
//     --project=tuka-prod \
//     --out=lib/core/firebase/firebase_options_prod.dart \
//     --ios-bundle-id=vn.tuka.app \
//     --android-package-name=vn.tuka.app
//
// Đổi tên class sinh ra thành `ProdFirebaseOptions`.
// ============================================================================

import 'package:firebase_core/firebase_core.dart';

class ProdFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnimplementedError(
        'Chưa cấu hình Firebase cho môi trường prod. '
        'Chạy flutterfire configure theo docs/SETUP.md.',
      );
}
