// ============================================================================
// CreationsRepository – lưu & quản lý danh sách video/thiệp đã tạo trên máy
// ----------------------------------------------------------------------------
// Mỗi lần xuất video hoặc lưu thiệp, app sao chép file kết quả vào
// `<appDocuments>/creations/` và ghi metadata JSON vào SharedPreferences.
// ============================================================================

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/logging/app_logger.dart';
import '../../content/data/content_repository.dart';
import '../domain/creation_item.dart';

class CreationsController extends Notifier<List<CreationItem>> {
  static const _prefsKey = 'my_creations_v1';
  final _log = AppLogger.tag('MyCreations');

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  List<CreationItem> build() {
    final raw = _prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = <CreationItem>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          final item = CreationItem.fromJson(entry);
          if (item.filePath.isNotEmpty && File(item.filePath).existsSync()) {
            items.add(item);
          }
        }
      }
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (e, s) {
      _log.w('Đọc danh sách sản phẩm đã tạo lỗi', e, s);
      return const [];
    }
  }

  Future<Directory> _creationsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/creations');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<void> _persist(List<CreationItem> items) async {
    await _prefs.setString(
      _prefsKey,
      jsonEncode([for (final i in items) i.toJson()]),
    );
  }

  Future<CreationItem> saveVideo({
    required File sourceVideo,
    required String title,
    required String templateName,
    required int durationSeconds,
    required bool isHd,
    Uint8List? thumbnailBytes,
  }) async {
    final now = DateTime.now();
    final id = 'vid_${now.millisecondsSinceEpoch}';
    final dir = await _creationsDir();
    final destVideo = File('${dir.path}/$id.mp4');
    await sourceVideo.copy(destVideo.path);

    String? thumbPath;
    if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
      final thumbFile = File('${dir.path}/${id}_thumb.jpg');
      await thumbFile.writeAsBytes(thumbnailBytes, flush: true);
      thumbPath = thumbFile.path;
    }

    final item = CreationItem(
      id: id,
      type: CreationType.video,
      title: title.trim().isEmpty ? templateName : title.trim(),
      templateName: templateName,
      filePath: destVideo.path,
      thumbnailPath: thumbPath,
      durationSeconds: durationSeconds,
      isHd: isHd,
      createdAt: now,
    );
    final next = [item, ...state];
    state = next;
    await _persist(next);
    _log.i('Đã lưu video vào Video của tôi: ${item.id}');
    return item;
  }

  Future<CreationItem> saveCard({
    required File sourceImage,
    required String title,
    required String templateName,
    required bool isVip,
  }) async {
    final now = DateTime.now();
    final id = 'card_${now.millisecondsSinceEpoch}';
    final dir = await _creationsDir();
    final destImg = File('${dir.path}/$id.png');
    await sourceImage.copy(destImg.path);

    final item = CreationItem(
      id: id,
      type: CreationType.card,
      title: title.trim().isEmpty ? templateName : title.trim(),
      templateName: templateName,
      filePath: destImg.path,
      thumbnailPath: destImg.path,
      isHd: isVip,
      createdAt: now,
    );
    final next = [item, ...state];
    state = next;
    await _persist(next);
    _log.i('Đã lưu thiệp vào Video của tôi: ${item.id}');
    return item;
  }

  Future<void> delete(String id) async {
    CreationItem? target;
    for (final item in state) {
      if (item.id == id) {
        target = item;
        break;
      }
    }
    if (target != null) {
      _tryDelete(target.filePath);
      if (target.thumbnailPath != null && target.thumbnailPath != target.filePath) {
        _tryDelete(target.thumbnailPath!);
      }
    }
    final next = [for (final item in state) if (item.id != id) item];
    state = next;
    await _persist(next);
    _log.i('Đã xoá $id');
  }

  void _tryDelete(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }
}

final myCreationsProvider =
    NotifierProvider<CreationsController, List<CreationItem>>(
  CreationsController.new,
  name: 'myCreationsProvider',
);
