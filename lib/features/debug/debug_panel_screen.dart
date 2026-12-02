// ============================================================================
// DebugPanelScreen – công cụ debug cho bản dev / bản thử nghiệm
// ----------------------------------------------------------------------------
// Mở: nhấn giữ logo TuKA ở Trang chủ, hoặc chạm 7 lần dòng "Phiên bản" ở
// Cài đặt. Chỉ hoạt động khi AppConfig.enableDebugPanel = true.
//
// Có gì:
//   1. Cấu hình tĩnh (AppConfig) + thông tin bản cài (AppInfo).
//   2. Cấu hình realtime `config/app` đang áp dụng (có cờ fromCache).
//   3. Kiểm tra nội dung: mỗi collection có bao nhiêu mục, mục nào bị ẨN và
//      VÌ SAO (enabled=false, chưa tới startAt, minAppVersion...).
//   4. Giả lập bắt buộc cập nhật (minVersion = 99.0.0) không cần sửa Firestore.
//   5. Xóa dấu cache nội dung -> lần sau tải lại từ server.
//   6. Xem 300 dòng log gần nhất, sao chép để gửi khi báo lỗi.
//   7. Đặt lại giới thiệu lần đầu; thử crash để kiểm tra Crashlytics.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/logging/app_logger.dart';
import '../../core/platform/app_info.dart';
import '../../core/utils/app_version.dart';
import '../content/data/content_repository.dart';
import '../content/domain/content_meta.dart';
import '../remote_config/data/remote_config_repository.dart';
import '../remote_config/domain/remote_app_config.dart';

/// Báo cáo mục bị ẩn của từng collection.
final _contentAuditProvider = FutureProvider.autoDispose<Map<String, List<String>>>(
  (ref) async {
    final filter = ref.watch(contentFilterProvider);
    final result = <String, List<String>>{};
    for (final c in FirestorePaths.contentCollections) {
      final snap = await FirebaseFirestore.instance.collection(c).get();
      final lines = <String>[];
      var visible = 0;
      for (final d in snap.docs) {
        final reason = filter.explain(ContentMeta.fromMap(d.id, d.data()));
        if (reason == null) {
          visible++;
        } else {
          lines.add('  ẩn ${d.id}: $reason');
        }
      }
      result[c] = ['hiện $visible / ${snap.docs.length}', ...lines];
    }
    return result;
  },
);

class DebugPanelScreen extends ConsumerWidget {
  const DebugPanelScreen({super.key});

  static final _log = AppLogger.tag('DebugPanel');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(appInfoProvider);
    final remote = ref.watch(remoteConfigProvider);
    final forcing = ref.watch(debugForceUpdateOverrideProvider) != null;
    final audit = ref.watch(_contentAuditProvider);
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.4);

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        );

    void snack(String m) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

    return Scaffold(
      appBar: AppBar(title: const Text('Debug Panel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          section('Bản build', [
            SelectableText(
              'AppInfo: $info\n'
              '${AppConfig.instance.toDebugMap().entries.map((e) => '${e.key}: ${e.value}').join('\n')}',
              style: mono,
            ),
          ]),
          section('config/app đang áp dụng', [
            SelectableText(remote.toString(), style: mono),
            Text(
              'Bị chặn cập nhật: ${remote.forceUpdate.isBlocking(info)}',
              style: mono,
            ),
          ]),
          section('Thao tác', [
            ListTile(
              title: const Text('Giả lập ngày (xem trước dịp lễ)'),
              subtitle: Text(
                ref.watch(debugNowOverrideProvider) == null
                    ? 'Đang dùng ngày thật'
                    : 'Đang giả lập: ${ref.watch(debugNowOverrideProvider)!.toIso8601String().substring(0, 10)}',
              ),
              trailing: ref.watch(debugNowOverrideProvider) == null
                  ? const Icon(Icons.event_outlined)
                  : IconButton(
                      tooltip: 'Về ngày thật',
                      icon: const Icon(Icons.close),
                      onPressed: () =>
                          ref.read(debugNowOverrideProvider.notifier).state = null,
                    ),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: ref.read(debugNowOverrideProvider) ?? now,
                  firstDate: DateTime(now.year - 1),
                  lastDate: DateTime(now.year + 3),
                  helpText: 'Xem app như vào ngày',
                );
                if (picked == null) return;
                _log.w('Giả lập ngày: $picked');
                ref.read(debugNowOverrideProvider.notifier).state =
                    DateTime(picked.year, picked.month, picked.day, 12);
              },
            ),
            SwitchListTile(
              title: const Text('Giả lập bắt buộc cập nhật'),
              subtitle: const Text('minVersion = 99.0.0, không sửa Firestore'),
              value: forcing,
              onChanged: (on) {
                _log.w('Giả lập bắt buộc cập nhật: $on');
                ref.read(debugForceUpdateOverrideProvider.notifier).state = on
                    ? ForceUpdateConfig(
                        enabled: true,
                        rules: {
                          info.platformKey: const PlatformUpdateRule(
                            minVersion: AppVersion(99, 0, 0),
                          ),
                        },
                        title: 'Cần cập nhật TuKA (giả lập)',
                        message: 'Đây là màn giả lập từ Debug Panel.',
                      )
                    : null;
              },
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () async {
                    await ref
                        .read(contentRepositoryProvider)
                        .invalidateAll(FirestorePaths.contentCollections);
                    ref.invalidate(_contentAuditProvider);
                    snack('Đã xóa dấu cache. Mở lại màn hình để tải từ server.');
                  },
                  child: const Text('Xóa cache nội dung'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await ref.read(sharedPrefsProvider).remove(kOnboardingDoneKey);
                    snack('Lần mở app sau sẽ hiện màn giới thiệu.');
                  },
                  child: const Text('Đặt lại giới thiệu'),
                ),
                OutlinedButton(
                  onPressed: () => FirebaseCrashlytics.instance.crash(),
                  child: const Text('Thử crash'),
                ),
              ],
            ),
          ]),
          section('Kiểm tra nội dung (mục bị ẩn và lý do)', [
            audit.when(
              data: (m) => SelectableText(
                m.entries.map((e) => '${e.key}: ${e.value.join('\n')}').join('\n'),
                style: mono,
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Lỗi: $e', style: mono),
            ),
          ]),
          section('Log gần nhất (${AppLogger.recent.length})', [
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: AppLogger.recent.join('\n')),
                    );
                    snack('Đã sao chép log');
                  },
                  child: const Text('Sao chép'),
                ),
                TextButton(
                  onPressed: AppLogger.clearRecent,
                  child: const Text('Xóa'),
                ),
              ],
            ),
            SelectableText(
              AppLogger.recent.reversed.take(150).join('\n'),
              style: mono.copyWith(fontSize: 11),
            ),
          ]),
        ],
      ),
    );
  }
}
