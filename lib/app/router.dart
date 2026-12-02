// ============================================================================
// Router – cấu hình go_router
// ----------------------------------------------------------------------------
// - Lần đầu mở app (chưa có cờ onboarding_done) -> chuyển tới /onboarding.
// - /debug chỉ mở được khi AppConfig.enableDebugPanel = true.
// - Log mọi lần chuyển màn (tag "Router") để dò luồng khi debug.
// Bắt buộc cập nhật KHÔNG xử lý ở đây mà ở UpdateGate (bọc ngoài router).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/logging/app_logger.dart';
import '../features/content/data/content_repository.dart';
import '../features/debug/debug_panel_screen.dart';
import '../features/greeting_card/presentation/card_editor_screen.dart';
import '../features/greeting_card/presentation/card_gallery_screen.dart';
import '../features/home/home_shell.dart';
import '../features/legal/legal_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/photo_permission_screen.dart';
import '../features/photo_picker/presentation/photo_picker_screen.dart';
import '../features/premium/presentation/paywall_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/video/presentation/compose_screen.dart';
import '../features/video/presentation/preview_screen.dart';
import '../features/video/presentation/rendering_screen.dart';
import '../features/video/presentation/share_screen.dart';
import '../features/video/presentation/template_detail_screen.dart';
import 'routes.dart';

/// Khóa SharedPreferences: đã xem giới thiệu chưa.
const kOnboardingDoneKey = 'onboarding_done';

final routerProvider = Provider<GoRouter>(
  (ref) {
    final prefs = ref.watch(sharedPrefsProvider);
    final log = AppLogger.tag('Router');

    return GoRouter(
      initialLocation: Routes.home,
      debugLogDiagnostics: AppConfig.instance.isDev,
      observers: [_LoggingObserver(log)],
      redirect: (context, state) {
        final done = prefs.getBool(kOnboardingDoneKey) ?? false;
        final loc = state.matchedLocation;
        final inOnboarding =
            loc == Routes.onboarding || loc == Routes.photoPermission;
        if (!done && !inOnboarding) return Routes.onboarding;
        if (loc == Routes.debug && !AppConfig.instance.enableDebugPanel) {
          log.w('Chặn mở /debug ở bản không bật Debug Panel');
          return Routes.home;
        }
        return null;
      },
      routes: [
        GoRoute(path: Routes.home, builder: (_, __) => const HomeShell()),
        GoRoute(
          path: Routes.onboarding,
          builder: (_, __) => const OnboardingScreen(),
        ),
        GoRoute(
          path: Routes.photoPermission,
          builder: (_, __) => const PhotoPermissionScreen(),
        ),
        GoRoute(
          path: '${Routes.templateDetail}/:id',
          builder: (_, s) => TemplateDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: Routes.pickPhotos,
          builder: (_, __) => const PhotoPickerScreen(),
        ),
        GoRoute(path: Routes.compose, builder: (_, __) => const ComposeScreen()),
        GoRoute(
          path: Routes.rendering,
          builder: (_, __) => const RenderingScreen(),
        ),
        GoRoute(path: Routes.preview, builder: (_, __) => const PreviewScreen()),
        GoRoute(path: Routes.share, builder: (_, __) => const ShareScreen()),
        GoRoute(
          path: Routes.cardGallery,
          builder: (_, __) => const CardGalleryScreen(),
        ),
        GoRoute(
          path: '${Routes.cardEditor}/:id',
          builder: (_, s) => CardEditorScreen(templateId: s.pathParameters['id']!),
        ),
        GoRoute(path: Routes.paywall, builder: (_, __) => const PaywallScreen()),
        GoRoute(path: Routes.settings, builder: (_, __) => const SettingsScreen()),
        GoRoute(path: Routes.debug, builder: (_, __) => const DebugPanelScreen()),
        GoRoute(
          path: Routes.privacy,
          builder: (_, __) => const LegalScreen(docType: LegalDocType.privacy),
        ),
        GoRoute(
          path: Routes.terms,
          builder: (_, __) => const LegalScreen(docType: LegalDocType.terms),
        ),
      ],
    );
  },
  name: 'routerProvider',
);

class _LoggingObserver extends NavigatorObserver {
  _LoggingObserver(this._log);

  final AppLogger _log;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log.d('push ${route.settings.name ?? route.settings}');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log.d('pop ${route.settings.name ?? route.settings}');
}
