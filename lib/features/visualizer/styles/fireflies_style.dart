import 'dart:math';

import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Luciérnagas": puntos de luz flotando que parpadean con el ritmo. Al
/// pausar, el Ticker se detiene y se quedan quietas.
class FirefliesStyle extends VisualizerStyle {
  @override
  String get name => 'Luciérnagas';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  final Pulse _pulse = Pulse();
  double _time = 0;

  /// Número de luciérnagas.
  static const int count = 16;

  /// Posiciones de reposo (normalizadas). Semilla fija: el enjambre es el
  /// mismo en cada entrada.
  late final List<Offset> _spots = () {
    final rnd = Random(21);
    return List.generate(
      count,
      (_) => Offset(rnd.nextDouble(), rnd.nextDouble()),
    );
  }();

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    _pulse.update(data);
    _time += _pulse.dt * (0.6 + _pulse.level * 0.8 + _pulse.kick * 2);
    final time = _time;
    final global = LiquidStyle.energy(data, 0, 1);

    for (var i = 0; i < count; i++) {
      final p = _spots[i];
      // Flotación suave alrededor de su posición de reposo.
      final x = p.dx * size.width + sin(time * 0.25 + i) * size.width * 0.012;
      final y = p.dy * size.height + cos(time * 0.2 + i * 1.3) * size.height * 0.03 -
          _pulse.kick * size.height * 0.04;
      final local = data[i % data.length].clamp(0.0, 1.0);
      final blink = 0.5 + 0.5 * sin(time * 1.1 + i * 2.3);
      final alpha = (0.10 + 0.62 * blink) * (0.45 + 0.55 * max(local, global * 0.5));
      final radius = (1.6 + 2.6 * local) * (1 + _pulse.kick * 0.5);
      final color = i.isEven ? AppTheme.accent : AppTheme.primaryLight;

      // Halo (sin blur: un círculo grande y tenue por debajo).
      canvas.drawCircle(
        Offset(x, y),
        radius * 2.8,
        Paint()..color = color.withValues(alpha: alpha * 0.22),
      );
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }
}
