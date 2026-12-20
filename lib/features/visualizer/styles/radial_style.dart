import 'dart:math';

import 'package:audi_rep/core/theme/app_theme.dart';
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

  final Stopwatch _clock = Stopwatch()..start();

  // Pico reciente del espectro: las canciones suaves llenaban el círculo de
  // puntos casi invisibles. Se sube la ganancia sin pasar de cierto límite.
  double _peak = 0.5;

  /// Cuánto se amplifica según el pico reciente ([peak] entre 0 y 1).
  static double gainFor(double peak) => 1 / peak.clamp(0.4, 1.0);

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    var frameMax = 0.0;
    for (final v in data) {
      frameMax = max(frameMax, v.clamp(0.0, 1.0).toDouble());
    }
    // Sube de golpe y baja despacio.
    _peak = frameMax > _peak ? frameMax : _peak * 0.995 + frameMax * 0.005;
    final gain = gainFor(_peak);

    final center = size.center(Offset.zero);
    final side = size.shortestSide;
    // La punta del rayo debe caber dentro del lienzo. Antes era
    // 0.5*side + 9: los rayos se salían siempre 9 px del lado corto (y el
    // strokeCap redondo añadía más), así que en vertical, donde el lienzo es
    // estrecho y alto, el círculo se recortaba a los lados. Ahora la punta
    // toca como máximo el borde con margen: el círculo llena exactamente el
    // lado menor en las dos orientaciones, sin cortarse.
    // El espectro se refleja para que el círculo no tenga un "corte".
    final total = data.length * 2;
    final stroke = max(3.0, side * innerFactor * 2 * pi / total * 0.55);
    final tip = side / 2 - stroke / 2 - 3;
    if (tip <= 8) return;
    // inner deja sitio para el rayo mínimo (5 px) antes de la punta.
    final inner = min(tip * 0.62, tip - 10);
    final reach = max(1.0, tip - inner - 9);
    final spin = _clock.elapsedMicroseconds / 1e6 * 0.12;

    final paint = Paint()
      ..color = color ?? AppTheme.primary
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(3.0, inner * 2 * pi / total * 0.55);

    for (var i = 0; i < total; i++) {
      final band = i < data.length ? i : total - 1 - i;
      final value = (data[band].clamp(0.0, 1.0) * gain).clamp(0.0, 1.0);
      final angle = (i + 0.5) / total * 2 * pi - pi / 2 + spin;
      final direction = Offset(cos(angle), sin(angle));
      // Rayo mínimo de 5 px: siempre se ve el aro, aun en silencio.
      canvas.drawLine(
        center + direction * (inner + 4),
        center + direction * (inner + 9 + reach * value),
        paint,
      );
    }
  }
}
