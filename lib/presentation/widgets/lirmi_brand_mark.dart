import 'package:flutter/material.dart';
import 'package:equiaprende/core/theme/app_theme.dart';

/// Logotipo de tres petalos de color (cian, ambar y violeta) al estilo Lirmi.
class LirmiBrandMark extends StatelessWidget {
  const LirmiBrandMark({
    super.key,
    this.size = 28,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final petalSize = size * 0.56;
    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 0,
              top: size * 0.04,
              child: Container(
                width: petalSize,
                height: petalSize,
                decoration: const BoxDecoration(
                  color: AppTheme.cyanAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: size * 0.04,
              child: Container(
                width: petalSize,
                height: petalSize,
                decoration: const BoxDecoration(
                  color: AppTheme.amberAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              left: (size - petalSize) / 2,
              bottom: 0,
              child: Container(
                width: petalSize,
                height: petalSize,
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
