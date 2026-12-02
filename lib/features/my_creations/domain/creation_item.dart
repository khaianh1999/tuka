// ============================================================================
// CreationItem – một video hoặc thiệp đã tạo và lưu cục bộ trên máy (Màn 12)
// ============================================================================

import 'package:flutter/foundation.dart';

enum CreationType { video, card }

@immutable
class CreationItem {
  const CreationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.templateName,
    required this.filePath,
    this.thumbnailPath,
    this.durationSeconds,
    this.isHd = false,
    required this.createdAt,
  });

  factory CreationItem.fromJson(Map<String, dynamic> m) => CreationItem(
        id: (m['id'] as String?) ?? '',
        type: m['type'] == 'card' ? CreationType.card : CreationType.video,
        title: (m['title'] as String?) ?? '',
        templateName: (m['templateName'] as String?) ?? '',
        filePath: (m['filePath'] as String?) ?? '',
        thumbnailPath: m['thumbnailPath'] as String?,
        durationSeconds: (m['durationSeconds'] as num?)?.toInt(),
        isHd: (m['isHd'] as bool?) ?? false,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (m['createdAtMs'] as num?)?.toInt() ?? 0,
        ),
      );

  final String id;
  final CreationType type;
  final String title;
  final String templateName;
  final String filePath;
  final String? thumbnailPath;
  final int? durationSeconds;
  final bool isHd;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'templateName': templateName,
        'filePath': filePath,
        if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        'isHd': isHd,
        'createdAtMs': createdAt.millisecondsSinceEpoch,
      };

  String get durationLabel {
    final s = durationSeconds ?? 0;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  String relativeDateLabel(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'hôm nay';
    if (diff == 1) return 'hôm qua';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}
