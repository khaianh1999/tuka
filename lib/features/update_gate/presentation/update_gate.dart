// ============================================================================
// UpdateGate – chặn TOÀN BỘ app khi bắt buộc cập nhật
// ----------------------------------------------------------------------------
// Đặt trong `MaterialApp.router(builder: ...)` (xem app/app.dart) nên nó bọc
// mọi màn hình, kể cả màn đang mở dở. Khi Firestore bật forceUpdate:
//   - ForceUpdateConfig.isBlocking(appInfo) == true
//     -> thay toàn bộ cây widget bằng ForceUpdateScreen, PopScope(canPop:false)
//        chặn nút Back Android và vuốt quay lại iOS.
//   - false -> trả về app bình thường.
//
// Vì nghe realtime, admin bật/tắt trên Console là máy đang mở app đổi ngay.
// Kiểm tra lại mỗi khi app quay về foreground (trường hợp người dùng vừa cập
// nhật xong thì app được cài lại và chạy bản mới -> tự hết bị chặn).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/platform/app_info.dart';
import '../../remote_config/data/remote_config_repository.dart';
import 'force_update_screen.dart';

class UpdateGate extends ConsumerWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;
  static final _log = AppLogger.tag('UpdateGate');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(appInfoProvider);
    final force = ref.watch(remoteConfigProvider.select((c) => c.forceUpdate));
    final blocked = force.isBlocking(info);

    if (!blocked) return child;

    final rule = force.ruleFor(info)!;
    _log.w('CHẶN: app ${info.version} < minVersion ${rule.minVersion} '
        '(${info.platformKey})');

    return PopScope(
      canPop: false,
      child: ForceUpdateScreen(
        title: force.title,
        message: force.message,
        currentVersion: info.version.toString(),
        minVersion: rule.minVersion.toString(),
        storeUrl: rule.storeUrl,
      ),
    );
  }
}
