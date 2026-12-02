// ============================================================================
// TukaApp – widget gốc
// ----------------------------------------------------------------------------
// Thứ tự bọc (ngoài -> trong):
//   MaterialApp.router
//     builder: UpdateGate      <- chặn toàn màn hình khi bắt buộc cập nhật
//       └── Navigator (go_router) <- các màn hình
// Theme đổi màu nhấn theo dịp lễ đang chạy (accentColorProvider).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../features/occasions/occasion.dart';
import '../features/update_gate/presentation/update_gate.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class TukaApp extends ConsumerWidget {
  const TukaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final accent = ref.watch(accentColorProvider);
    final background = ref.watch(backgroundColorProvider);

    return MaterialApp.router(
      title: AppConfig.instance.appName,
      debugShowCheckedModeBanner: AppConfig.instance.isDev,
      theme: AppTheme.dark(accent: accent, background: background),
      routerConfig: router,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => UpdateGate(child: child ?? const SizedBox()),
    );
  }
}
