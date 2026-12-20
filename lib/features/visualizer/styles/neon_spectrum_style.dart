import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/styles/blocks_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Espectro neón": la variante neón de Bloques retro. Las barras del
/// espectro se cuantizan a cinco escalones y se apilan como bloques, pero
/// cada columna lleva por debajo una pasada de halo (glow), la técnica de
/// Espejo neón: el resplandor se colorea en los huecos entre bloques y los
/// bloques sólidos van encima. Sin `ImageFilter.blur`, que costaría frames.
class NeonSpectrumStyle extends VisualizerStyle {
  @override
  String get name => 'Espectro neón';

  /// Si es null se usa el color del tema.
  final Color? color;
  final double spacing;

  NeonSpectrumStyle({this.color, this.spacing = 3.0});

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    final count = data.length;
    final barWidth = (size.width - spacing * (count - 1)) / count;
    if (barWidth <= 0) return;
    final radius = Radius.circular(barWidth < 6 ? 1.5 : 3);
    final cellHeight = size.height / BlocksStyle.levels;
    final gap = (cellHeight * 0.22).clamp(1.0, 4.0);
    final base = color ?? AppTheme.primary;
    final haloPaint = Paint()..color = base.withValues(alpha: 0.28);

    for (var i = 0; i < count; i++) {
      final q = BlocksStyle.quantize(data[i]);
      final n = (q * BlocksStyle.levels).round();
      if (n == 0) continue;
      final x = i * (barWidth + spacing);
      // Halo de la columna: una sola pasada por barra, por detrás de los
      // bloques; el resplandor asoma en los huecos entre bloques.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x,
            size.height - n * cellHeight,
            barWidth,
            n * cellHeight - gap,
          ).inflate(3),
          Radius.circular(radius.x + 3),
        ),
        haloPaint,
      );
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
