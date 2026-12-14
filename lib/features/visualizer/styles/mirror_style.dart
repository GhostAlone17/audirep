import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Espejo neón": el espectro sale simétrico desde una línea central,
/// con una pasada de resplandor (glow) por debajo del trazo brillante.
///
/// Se pinta en dos pasadas por barra: primero una forma más ancha y translúcida
/// que simula el halo, y encima el núcleo sólido. Así se ve "neón" sin
/// depender de `ImageFilter.blur`, que costaría frames en pantallas grandes.
class MirrorStyle extends VisualizerStyle {
  @override
  String get name => 'Espejo neón';

  /// Si es null se usa el color del tema.
  final Color? color;

  MirrorStyle({this.color});

  /// Altura mínima de cada mitad de barra, para que el espejo nunca desaparezca.
  static const double idleHalf = 3.0;

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    const spacing = 2.0;
    final count = data.length;
    final barWidth = (size.width - spacing * (count - 1)) / count;
    if (barWidth <= 0) return;

    final mid = size.height / 2;
    final radius = Radius.circular(barWidth / 2);
    final core = color ?? AppTheme.primary;
    final halo = core.withValues(alpha: 0.28);

    final haloPaint = Paint()..color = halo;
    final corePaint = Paint()..color = core;

    // Línea central tenue: da referencia aunque no haya sonido.
    canvas.drawLine(
      Offset(0, mid),
      Offset(size.width, mid),
      Paint()
        ..color = core.withValues(alpha: 0.25)
        ..strokeWidth = 1,
    );

    for (var i = 0; i < count; i++) {
      final value = data[i].clamp(0.0, 1.0);
      final half = idleHalf + (mid - idleHalf) * value;
      final rect = Rect.fromLTWH(
        i * (barWidth + spacing),
        mid - half,
        barWidth,
        half * 2,
      );
      // Halo: 4 px más ancho y más alto por cada lado.
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(4), Radius.circular(radius.x + 4)),
        haloPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        corePaint,
      );
    }
  }
}
