// ============================================================================
// CardExporter – chụp thiệp thành PNG 1080x1350 và lưu vào thư viện ảnh
// ----------------------------------------------------------------------------
// Thiệp hiển thị trên màn hình ở kích thước nhỏ (vd 330x412). Khi xuất, ta
// chụp RepaintBoundary với pixelRatio = exportWidth / displayWidth nên ảnh ra
// đúng 1080 px chiều ngang, chữ vẫn sắc nét vì được vẽ lại ở độ phân giải cao.
// ============================================================================

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';

abstract final class CardExporter {
  static final _log = AppLogger.tag('CardExport');

  /// Trả về file PNG đã lưu (bản sao trong thư mục tạm, dùng để chia sẻ).
  static Future<File> exportAndSave(GlobalKey boundaryKey) async {
    try {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final targetWidth = AppConfig.instance.cardExportWidth;
      final ratio = targetWidth / boundary.size.width;
      final image = await boundary.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = data!.buffer.asUint8List();
      _log.i('Chụp thiệp ${image.width}x${image.height}, ${bytes.length} bytes');

      final name = 'tuka_thiep_${DateTime.now().millisecondsSinceEpoch}.png';
      await PhotoManager.editor.saveImage(bytes, filename: name, title: 'TuKA');

      final tmp = await getTemporaryDirectory();
      final file = File('${tmp.path}/$name');
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } catch (e, s) {
      _log.e('Xuất thiệp lỗi', e, s);
      throw AppException(
        ErrorCodes.exportFailed,
        'Không lưu được thiệp. Kiểm tra quyền ảnh rồi thử lại nhé.',
        cause: e,
        stack: s,
      );
    }
  }
}
