import 'dart:math';

import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo radial: círculo alrededor de la carátula.
class RadialStyle extends VisualizerStyle {
  @override
  String get name => 'Radial';

  final Color color;
  final Color backgroundColor;

  RadialStyle({
    this.color = const Color(0xFF6C5CE7),
    this.backgroundColor = const Color(0xFF0A0A0A),
  });

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.25;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final path = Path();
    final points = data.length;

    for (int i = 0; i < points; i++) {
      final angle = (i / points) * 2 * pi;
      final value = data[i].clamp(0.0, 1.0);
      final radius = baseRadius + (size.width * 0.2) * value;

      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    path.close();
    canvas.drawPath(path, paint);
  }
}
