import 'dart:math';

import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Túnel de pulsos": anillos concéntricos que avanzan desde el centro
/// hacia afuera. Cada anillo nace con el energía de una banda del espectro,
/// así los graves lanzan anillos gruesos y los agudos, finos.
class TunnelStyle extends VisualizerStyle {
  @override
  String get name => 'Túnel de pulsos';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  /// Si es null se usa el color del tema.
  final Color? color;

  TunnelStyle({this.color});

  final Pulse _pulse = Pulse();
  double _time = 0;

  /// Número de anillos en vuelo a la vez.
  static const int ringCount = 7;

  /// Energía media de la primera cuarta parte del espectro (los graves).
  static double bassEnergy(List<double> data) {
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

    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;
    _pulse.update(data);
    _time += _pulse.dt * (0.4 + _pulse.level * 1.2 + _pulse.kick * 4);
    final time = _time;
    final bass = bassEnergy(data);

    for (var r = 0; r < ringCount; r++) {
      // Cada anillo avanza en su propia fase; al llegar a 1 vuelve a nacer.
      final phase = (time * 0.32 + r / ringCount) % 1.0;
      final band = (r * data.length / ringCount).floor().clamp(0, data.length - 1);
      final energy = data[band].clamp(0.0, 1.0);
      final radius = maxRadius * (0.12 + 0.88 * phase) * (1 + _pulse.kick * 0.08);
      // Se desvanece conforme se aleja y envejece.
      final alpha = (1 - phase) * (0.2 + 0.8 * energy);
      final stroke = 1.5 + 7 * energy * (1 - phase);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = (color ?? AppTheme.primaryLight).withValues(alpha: alpha),
      );
    }

    // Núcleo que respira con los graves.
    final coreRadius = 6 + 16 * bass + 8 * _pulse.kick;
    canvas.drawCircle(
      center,
      coreRadius,
      Paint()..color = AppTheme.accent.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      center,
      coreRadius + 4 + 10 * bass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppTheme.accent.withValues(alpha: 0.3),
    );
  }
}
