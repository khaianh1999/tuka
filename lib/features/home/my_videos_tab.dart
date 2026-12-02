// ============================================================================
// Màn 12 – Video của tôi (tab "Video")
// ----------------------------------------------------------------------------
// MVP: video/thiệp đã lưu nằm trong Thư viện ảnh của máy (album "TuKA" tùy
// nền tảng), nên tab này hướng người dùng mở Thư viện ảnh. Sao lưu Drive/iCloud
// và danh sách dự án (lưới video có thời lượng, nhãn HD) là việc của Mùa 2
// (tài liệu mục 3).
// ============================================================================

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

class MyVideosTab extends StatelessWidget {
  const MyVideosTab({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
        children: [
          Semantics(
            header: true,
            child: Text('Video của tôi', style: AppTheme.display(32)),
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              Icon(Icons.smartphone_rounded, size: 14, color: AppColors.textMuted),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Video và thiệp lưu trên máy này',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Sao lưu Drive: chỉ là dòng "Sắp ra mắt", không bấm được.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.cloud_upload_outlined, size: 18, color: accent),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sao lưu vào Drive của bạn',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      SizedBox(height: 1),
                      Text('Đổi máy không mất video. Sắp ra mắt.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Chưa có danh sách video trong app: hướng người dùng mở Thư viện ảnh.
          Container(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.ivory.withValues(alpha: 0.10)),
            ),
            child: Column(
              children: [
                Icon(Icons.smart_display_outlined, size: 36, color: accent),
                const SizedBox(height: 12),
                const Text(
                  'Video và thiệp đã lưu ngay trong Thư viện ảnh của máy.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: AppColors.textMuted, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
