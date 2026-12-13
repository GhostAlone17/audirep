import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo clásico de barras (espectro).
class BarsStyle extends VisualizerStyle {
  @override
  String get name => 'Barras';

  final Color color;
  final double barWidth;
  final double spacing;

  BarsStyle({
    this.color = const Color(0xFF6C5CE7),
    this.barWidth = 4.0,
    this.spacing = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final availableWidth = size.width;
    final totalBarWidth = barWidth + spacing;
    final count = (availableWidth / totalBarWidth).floor().clamp(1, data.length);

    final centerY = size.height / 2;
    const maxBarHeightFactor = 0.8;

    for (int i = 0; i < count; i++) {
      final value = data[i % data.length].clamp(0.0, 1.0);
      final barHeight = size.height * maxBarHeightFactor * value;

      final x = i * totalBarWidth;
      final y = centerY - barHeight / 2;

      canvas.drawRect(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        paint,
      );
    }
  }
}
