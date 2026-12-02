// ============================================================================
// TukaWordmark – logo chữ "Tu" + "KA" nghiêng màu nhấn
// ----------------------------------------------------------------------------
// Màu "KA" lấy theo màu nhấn của theme (đổi theo dịp lễ).
// ============================================================================

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

class TukaWordmark extends StatelessWidget {
  const TukaWordmark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'TuKA',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          // Logo giữ font có chân (nhận diện thương hiệu), khác font giao diện.
          style: AppTheme.display(size).copyWith(
            fontFamily: AppTheme.brandSerif,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.02 * size,
          ),
          children: [
            const TextSpan(text: 'Tu'),
            TextSpan(
              text: 'KA',
              style: TextStyle(fontStyle: FontStyle.italic, color: accent),
            ),
          ],
        ),
      ),
    );
  }
}
