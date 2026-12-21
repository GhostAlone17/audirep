import 'dart:math';

import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Orbe": esfera que respira con los graves y anillos lentos que se
/// desvanecen al alejarse.
class OrbStyle extends VisualizerStyle {
  @override
  String get name => 'Orbe';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  final Pulse _pulse = Pulse();
  double _time = 0;

  /// Número de anillos en vuelo.
  static const int ringCount = 2;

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
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;

    // Núcleo que respira con los graves.
    final coreRadius = maxRadius * (0.10 + 0.09 * bass) * (1 + _pulse.kick * 0.3);
    canvas.drawCircle(
      center,
      coreRadius * 3,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppTheme.accent.withValues(alpha: 0.38),
            AppTheme.accent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: coreRadius * 3)),
    );
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()..color = AppTheme.accent.withValues(alpha: 0.9),
    );

    // Anillos lentos que nacen en el núcleo y se desvanecen afuera.
    for (var r = 0; r < ringCount; r++) {
      final phase = (time * 0.22 + r / ringCount) % 1.0;
      final radius = coreRadius + maxRadius * 0.8 * phase;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * (1 - phase) + 0.6
          ..color = AppTheme.primaryLight.withValues(
            alpha: (1 - phase) * (0.25 + 0.45 * bass),
          ),
      );
    }
  }
}
