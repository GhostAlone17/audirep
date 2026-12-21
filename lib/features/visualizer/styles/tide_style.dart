import 'dart:math';

import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Marea": tres crestas de olas moviéndose a ritmos distintos, cada una
/// a su altura. El volumen sube la altura de las olas.
class TideStyle extends VisualizerStyle {
  @override
  String get name => 'Marea';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  final Pulse _pulse = Pulse();
  double _time = 0;

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    _pulse.update(data);
    _time += _pulse.dt * (0.6 + _pulse.level * 0.8 + _pulse.kick * 2);
    final time = _time;
    final levels = [
      LiquidStyle.energy(data, 0, 0.4),
      LiquidStyle.energy(data, 0.4, 0.7),
      LiquidStyle.energy(data, 0.7, 1),
    ];
    final volume = LiquidStyle.energy(data, 0, 1);
    final colors = [AppTheme.primary, AppTheme.primaryLight, AppTheme.accent];

    for (var layer = 0; layer < 3; layer++) {
      final level = levels[layer];
      // Cada ola flota a su altura; el volumen global amplifica la subida.
      final base = size.height * (0.30 + 0.22 * layer);
      final amplitude =
          size.height * (0.05 + 0.16 * level) * (0.65 + 0.6 * volume) * (1 + _pulse.kick * 0.35);
      final waves = 1.2 + layer * 0.5;
      final phase = time * (0.5 + layer * 0.27) + layer * 2.1;

      double heightAt(double x) {
        final t = x / size.width * 2 * pi;
        return base +
            amplitude *
                (0.72 * sin(t * waves + phase) +
                    0.28 * sin(t * waves * 2.1 - phase * 1.3));
      }

      final crest = Path()..moveTo(0, heightAt(0));
      for (var x = 6.0; x < size.width; x += 6) {
        crest.lineTo(x, heightAt(x));
      }
      crest.lineTo(size.width, heightAt(size.width));

      // Relleno tenue hacia abajo para dar cuerpo a la ola.
      final fill = Path.from(crest)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..color = colors[layer].withValues(alpha: 0.10 + 0.10 * level),
      );

      // Cresta brillante encima.
      canvas.drawPath(
        crest,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 - layer * 0.4
          ..strokeCap = StrokeCap.round
          ..color = colors[layer]
              .withValues(alpha: (0.72 - layer * 0.14) * (0.55 + 0.45 * level)),
      );
    }
  }
}
