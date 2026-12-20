import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Bloques retro": barras cuantizadas a cinco escalones dibujadas como
/// bloques apilados, como el ecualizador de los reproductores de los 2000.
/// La altura salta de bloque en bloque (sin reloj: el salto lo da el FFT).
class BlocksStyle extends VisualizerStyle {
  @override
  String get name => 'Bloques retro';

  /// Si es null se usa el color del tema.
  final Color? color;
  final double spacing;

  /// Niveles de altura (10 = cinco escalones, porque se pinta de dos en dos).
  static const int levels = 10;

  BlocksStyle({this.color, this.spacing = 3.0});

  /// Cuantiza un valor a cinco escalones (0, 0.2, 0.4, 0.6, 0.8, 1).
  static double quantize(double value) =>
      (value.clamp(0.0, 1.0) * 5).round() / 5;

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    final count = data.length;
    final barWidth = (size.width - spacing * (count - 1)) / count;
    if (barWidth <= 0) return;
    final radius = Radius.circular(barWidth < 6 ? 1.5 : 3);
    final cellHeight = size.height / levels;
    final gap = (cellHeight * 0.22).clamp(1.0, 4.0);
    final base = color ?? AppTheme.primary;

    for (var i = 0; i < count; i++) {
      final q = quantize(data[i]);
      final n = (q * levels).round();
      final x = i * (barWidth + spacing);
      for (var j = 0; j < n; j++) {
        final top = size.height - (j + 1) * cellHeight;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, top, barWidth, cellHeight - gap),
            radius,
          ),
          Paint()
            ..color = n <= 1
                ? base
                : Color.lerp(base, AppTheme.accent, j / (n - 1)) ?? base,
        );
      }
    }
  }
}
