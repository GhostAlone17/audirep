import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo clásico de barras (espectro): ocupa todo el ancho y crece desde la
/// parte inferior de su área.
class BarsStyle extends VisualizerStyle {
  @override
  String get name => 'Barras';

  /// Si es null se usa el color del tema.
  final Color? color;
  final double spacing;

  BarsStyle({
    this.color,
    this.spacing = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty) return;

    final paint = Paint()..color = color ?? AppTheme.primary;
    final count = data.length;
    final barWidth = (size.width - spacing * (count - 1)) / count;
    if (barWidth <= 0) return;
    final radius = Radius.circular(barWidth / 2);
    const idleHeight = 3.0;

    for (var i = 0; i < count; i++) {
      final value = data[i].clamp(0.0, 1.0);
      final height = idleHeight + (size.height - idleHeight) * value;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
              i * (barWidth + spacing), size.height - height, barWidth, height),
          radius,
        ),
        paint,
      );
    }
  }
}
