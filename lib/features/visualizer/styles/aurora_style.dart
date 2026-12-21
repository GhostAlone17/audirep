import 'dart:math';

import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Aurora": cintas verticales de luz que ondulan lentamente sobre un
/// fondo de estrellas. Los graves suben el brillo de las cintas.
class AuroraStyle extends VisualizerStyle {
  @override
  String get name => 'Aurora';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  final Pulse _pulse = Pulse();
  double _time = 0;

  /// Número de cintas de luz.
  static const int ribbonCount = 7;

  /// Estrellas fijas (posición normalizada de cada una). La semilla hace que
  /// el cielo sea el mismo en cada entrada.
  late final List<Offset> _stars = () {
    final rnd = Random(7);
    return List.generate(
      14,
      (_) => Offset(rnd.nextDouble(), rnd.nextDouble()),
    );
  }();

  /// Energía media de los graves (primera cuarta parte del espectro).
  static double _bass(List<double> data) {
    if (data.isEmpty) return 0;
    final end = max(1, data.length ~/ 4);
    var sum = 0.0;
    for (var i = 0; i < end && i < data.length; i++) {
      sum += data[i].clamp(0.0, 1.0);
    }
    return sum / min(end, data.length);
  }

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    _pulse.update(data);
    _time += _pulse.dt * (0.6 + _pulse.level * 0.8 + _pulse.kick * 2);
    final time = _time;
    final bass = _bass(data);

    // Estrellas: parpadeo lento y brillo extra con los graves.
    final starPaint = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final p = _stars[i];
      final tw = 0.5 + 0.5 * sin(time * 0.7 + i * 1.7);
      starPaint.color = AppTheme.primaryLight.withValues(
        alpha: (0.08 + 0.32 * tw) * (0.5 + 0.5 * bass),
      );
      canvas.drawCircle(
        Offset(p.dx * size.width, p.dy * size.height),
        1.2 + 1.3 * tw,
        starPaint,
      );
    }

    // Cintas de luz ondulando.
    final ribbonPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final ampBase = size.width * 0.028;
    for (var i = 0; i < ribbonCount; i++) {
      final x0 = size.width * (i + 0.5) / ribbonCount;
      final phase = time * (0.32 + 0.09 * (i % 3)) + i * 1.9;
      final amp = ampBase * (1 + _pulse.kick * 0.9) * (0.7 + 0.45 * ((i * 5) % 3));
      final wavelength = max(24.0, size.height * 0.5);

      final path = Path();
      for (var y = -6.0, first = true; y <= size.height + 6; y += 7) {
        final x = x0 + amp * sin(y / wavelength * pi + phase);
        if (first) {
          path.moveTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
        }
      }
      ribbonPaint
        ..strokeWidth = 3 + 2 * (i % 3)
        ..color = (i.isEven ? AppTheme.accent : AppTheme.primaryLight)
            .withValues(alpha: (0.24 + 0.42 * (0.4 + 0.6 * bass)));
      canvas.drawPath(path, ribbonPaint);
    }
  }
}
