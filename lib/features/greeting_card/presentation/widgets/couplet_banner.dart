// ============================================================================
// CoupletBanner – một vế câu đối: dải đỏ viền vàng, mỗi chữ một dòng (dọc)
// Chữ quốc ngữ không xoay; xếp từng tiếng chồng lên nhau theo lối câu đối Việt.
// ============================================================================

import 'package:flutter/material.dart';

class CoupletBanner extends StatelessWidget {
  const CoupletBanner({
    super.key,
    required this.line,
    required this.fontFamily,
    required this.fontSize,
    required this.color,
    required this.width,
  });

  final String line;
  final String fontFamily;
  final double fontSize;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final words = line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return Container(
      width: width,
      padding: EdgeInsets.symmetric(vertical: fontSize * 0.5),
      decoration: BoxDecoration(
        color: const Color(0xEB8C0816),
        borderRadius: BorderRadius.circular(width * 0.12),
        border: Border.all(color: const Color(0xFFE8B931), width: 1.5),
        boxShadow: const [BoxShadow(blurRadius: 12, color: Color(0x59000000))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final w in words)
            // Tiếng dài ("chưng", "thịnh") co lại thay vì bị cắt.
            Padding(
              padding: EdgeInsets.symmetric(horizontal: width * 0.06),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: fontSize,
                    height: 1.3,
                    color: color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
