// ============================================================================
// ProviderLogger – log mọi thay đổi trạng thái của Riverpod (chỉ dev)
// ----------------------------------------------------------------------------
// Bật trong bootstrap khi AppConfig.isDev. Giúp theo dõi: provider nào được
// tạo, đổi giá trị thành gì, provider nào lỗi. Rất hữu ích khi debug luồng
// Firestore -> provider -> UI.
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_logger.dart';

class ProviderLogger extends ProviderObserver {
  ProviderLogger();

  final _log = AppLogger.tag('Riverpod');

  String _name(ProviderBase<Object?> p) => p.name ?? p.runtimeType.toString();

  /// Rút gọn giá trị dài để log không bị tràn.
  String _short(Object? value) {
    final s = value.toString();
    return s.length > 160 ? '${s.substring(0, 160)}…' : s;
  }

  @override
  void didAddProvider(
    ProviderBase<Object?> provider,
    Object? value,
    ProviderContainer container,
  ) {
    _log.v('+ ${_name(provider)} = ${_short(value)}');
  }

  @override
  void didUpdateProvider(
    ProviderBase<Object?> provider,
    Object? previousValue,
    Object? newValue,
    ProviderContainer container,
  ) {
    _log.v('~ ${_name(provider)} -> ${_short(newValue)}');
  }

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    _log.e('! ${_name(provider)} lỗi', error, stackTrace);
  }
}
