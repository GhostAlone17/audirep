import 'dart:math';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo osciloscopio: línea suave tipo onda sinusoidal.
class OscilloscopeStyle extends VisualizerStyle {
  @override
  String get name => 'Osciloscopio';

  final Color color;
  final double strokeWidth;

  OscilloscopeStyle({
    this.color = const Color(0xFF6C5CE7),
    this.strokeWidth = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final centerY = size.height / 2;
    final points = data.length;
    final amplitude = size.height * 0.35;

    for (int i = 0; i < points; i++) {
      final x = (i / (points - 1)) * size.width;
      final value = data[i].clamp(0.0, 1.0);
      final y = centerY - (value - 0.5) * amplitude * 2;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        // Curva suave con cuadráticas.
        final prevX = ((i - 1) / (points - 1)) * size.width;
        final midX = (prevX + x) / 2;
        path.quadraticBezierTo(midX, path.computeMetrics().isEmpty ? y : y, x, y);
      }
    }

    canvas.drawPath(path, paint);
  }
}
