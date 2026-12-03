// ============================================================================
// UpdateGate – chặn TOÀN BỘ app khi bắt buộc cập nhật
// ----------------------------------------------------------------------------
// Đặt trong `MaterialApp.router(builder: ...)` (xem app/app.dart) nên nó bọc
// mọi màn hình, kể cả màn đang mở dở. Khi Firestore bật forceUpdate:
//   - ForceUpdateConfig.isBlocking(appInfo) == true
//     -> thay toàn bộ cây widget bằng ForceUpdateScreen và nuốt nút Back
//        (xem _UpdateGateState). iOS không có Back hệ thống, màn này cũng
//        không phải route nên không vuốt quay lại được.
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

class UpdateGate extends ConsumerStatefulWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateGate> createState() => _UpdateGateState();
}

// PopScope KHÔNG dùng được ở đây: UpdateGate nằm trong MaterialApp.builder,
// phía trên Navigator, nên không có ModalRoute nào để PopScope đăng ký. Khi bị
// chặn, Router cũng bị gỡ khỏi cây -> nút Back không ai xử lý và Android đóng
// app. Cách làm: gate tự là WidgetsBindingObserver (đăng ký trước Router nên
// được hỏi trước) và nuốt didPopRoute khi đang chặn; đồng thời báo cho hệ điều
// hành rằng Flutter tự xử lý Back (cần cho predictive back Android 14+).
class _UpdateGateState extends ConsumerState<UpdateGate> with WidgetsBindingObserver {
  static final _log = AppLogger.tag('UpdateGate');
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    if (_blocked) _log.d('Chặn nút Back trên màn bắt buộc cập nhật');
    return _blocked;
  }

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(appInfoProvider);
    final force = ref.watch(remoteConfigProvider.select((c) => c.forceUpdate));
    final blocked = force.isBlocking(info);
    if (blocked != _blocked) {
      _blocked = blocked;
      if (blocked) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _blocked) {
            const NavigationNotification(canHandlePop: true).dispatch(context);
          }
        });
      }
    }

    if (!blocked) return widget.child;

    final rule = force.ruleFor(info)!;
    _log.w('CHẶN: app ${info.version} < minVersion ${rule.minVersion} '
        '(${info.platformKey})');

    return ForceUpdateScreen(
      title: force.title,
      message: force.message,
      currentVersion: info.version.toString(),
      minVersion: rule.minVersion.toString(),
      storeUrl: rule.storeUrl,
    );
  }
}
