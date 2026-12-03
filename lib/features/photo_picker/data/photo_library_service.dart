// ============================================================================
// PhotoLibraryService – đọc thư viện ảnh trên máy (KHÔNG tải lên đâu cả)
// ----------------------------------------------------------------------------
// - requestAccess(): xin quyền. Chấp nhận cả "toàn bộ" và "chỉ một số ảnh"
//   (iOS limited / Android 14 partial).
// - loadByMonth(): lấy tối đa [limit] ảnh mới nhất, nhóm theo tháng.
// - suggest(): gợi ý ảnh "đẹp nhất năm" bằng quy tắc đơn giản, chạy offline:
//     + bỏ ảnh chụp màn hình (theo tên/đường dẫn) và ảnh quá nhỏ
//     + rải đều các tháng, mỗi tháng lấy ảnh mới nhất trước
//   Sau này có thể thay bằng mô hình chấm điểm ảnh chạy trên máy.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';

@immutable
class MonthGroup {
  const MonthGroup({required this.year, required this.month, required this.assets});

  final int year;
  final int month;
  final List<AssetEntity> assets;

  String get label => 'Tháng $month/$year';
}

/// Chỉ xin quyền ẢNH. Mặc định photo_manager xin cả ảnh lẫn video
/// (RequestType.common); manifest không khai báo READ_MEDIA_VIDEO nên Android
/// luôn trả về `limited` dù người dùng đã chọn "Cho phép tất cả".
const kPhotoPermissionOption = PermissionRequestOption(
  androidPermission: AndroidPermission(type: RequestType.image, mediaLocation: false),
);

class PhotoLibraryService {
  final _log = AppLogger.tag('PhotoLibrary');

  Future<bool> requestAccess() async {
    final state = await PhotoManager.requestPermissionExtend(
      requestOption: kPhotoPermissionOption,
    );
    _log.i('Quyền ảnh: $state (hasAccess=${state.hasAccess})');
    return state.hasAccess;
  }

  Future<List<MonthGroup>> loadByMonth({int limit = 800}) async {
    if (!await requestAccess()) {
      throw const AppException(
        ErrorCodes.photoDenied,
        'TuKA cần quyền xem ảnh để gợi ý khoảnh khắc. Bạn bật trong Cài đặt nhé.',
      );
    }
    final paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
    );
    if (paths.isEmpty) return const [];
    final sw = Stopwatch()..start();
    final assets = await paths.first.getAssetListPaged(page: 0, size: limit);

    final byMonth = <String, List<AssetEntity>>{};
    for (final a in assets) {
      if (_isLikelyScreenshot(a) || a.width < 600 || a.height < 600) continue;
      final dt = a.createDateTime;
      byMonth.putIfAbsent('${dt.year}-${dt.month}', () => []).add(a);
    }
    final groups = byMonth.entries.map((e) {
      final parts = e.key.split('-');
      return MonthGroup(
        year: int.parse(parts[0]),
        month: int.parse(parts[1]),
        assets: e.value..sort((a, b) => b.createDateTime.compareTo(a.createDateTime)),
      );
    }).toList()
      ..sort((a, b) => b.year != a.year ? b.year - a.year : b.month - a.month);

    _log.i('Đọc ${assets.length} ảnh -> ${groups.length} tháng '
        'trong ${sw.elapsedMilliseconds}ms');
    return groups;
  }

  /// Rải đều theo tháng cho tới khi đủ [count] ảnh. Trả về theo thời gian tăng dần
  /// để video kể chuyện từ đầu năm tới cuối năm.
  List<AssetEntity> suggest(List<MonthGroup> groups, int count) {
    final picked = <AssetEntity>[];
    var round = 0;
    while (picked.length < count) {
      var added = false;
      for (final g in groups) {
        if (round < g.assets.length && picked.length < count) {
          picked.add(g.assets[round]);
          added = true;
        }
      }
      if (!added) break;
      round++;
    }
    picked.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
    _log.d('Gợi ý ${picked.length}/$count ảnh');
    return picked;
  }

  bool _isLikelyScreenshot(AssetEntity a) {
    final hint = '${a.title ?? ''} ${a.relativePath ?? ''}'.toLowerCase();
    return hint.contains('screenshot') || hint.contains('ảnh chụp màn hình');
  }
}

final photoLibraryServiceProvider = Provider<PhotoLibraryService>(
  (ref) => PhotoLibraryService(),
  name: 'photoLibraryServiceProvider',
);

/// Ảnh theo tháng, tải một lần khi vào màn chọn ảnh.
final photoGroupsProvider = FutureProvider.autoDispose<List<MonthGroup>>(
  (ref) => ref.watch(photoLibraryServiceProvider).loadByMonth(),
  name: 'photoGroupsProvider',
);
