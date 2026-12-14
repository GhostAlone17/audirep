import 'package:audi_rep/core/theme/app_theme.dart';
import 'dart:math';

import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo radial: rayos alrededor de la carátula.
class RadialStyle extends VisualizerStyle {
  @override
  String get name => 'Radial';

  /// Radio interior como fracción del lado menor del área.
  static const double innerFactor = 0.31;

  /// Si es null se usa el color del tema.
  final Color? color;

  RadialStyle({this.color});

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty) return;

    final center = size.center(Offset.zero);
    final side = size.shortestSide;
    final inner = side * innerFactor;
    final reach = side * 0.18;
    // El espectro se refleja para que el círculo no tenga un "corte".
    final total = data.length * 2;

    final paint = Paint()
      ..color = color ?? AppTheme.primary
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(2.0, inner * 2 * pi / total * 0.5);

    for (var i = 0; i < total; i++) {
      final band = i < data.length ? i : total - 1 - i;
      final value = data[band].clamp(0.0, 1.0);
      final angle = (i + 0.5) / total * 2 * pi - pi / 2;
      final direction = Offset(cos(angle), sin(angle));
      canvas.drawLine(
        center + direction * inner,
        center + direction * (inner + 2 + reach * value),
        paint,
      );
    }
  }
}
