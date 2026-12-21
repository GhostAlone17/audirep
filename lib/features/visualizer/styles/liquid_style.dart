import 'dart:math';

import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda líquida: tres capas de "agua" (graves, medios y agudos). Cada una sube
/// y se agita según la energía de su zona del espectro.
class LiquidStyle extends VisualizerStyle {
  @override
  String get name => 'Líquido';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  final Pulse _pulse = Pulse();
  double _time = 0;

  /// Media de una zona del espectro, con [from] y [to] entre 0 y 1.
  static double energy(List<double> data, double from, double to) {
    if (data.isEmpty) return 0;
    final start = (data.length * from).floor().clamp(0, data.length - 1);
    final end = (data.length * to).ceil().clamp(start + 1, data.length);
    var sum = 0.0;
    for (var i = start; i < end; i++) {
      sum += data[i].clamp(0.0, 1.0);
    }
    return sum / (end - start);
  }

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    _pulse.update(data);
    _time += _pulse.dt * (0.4 + _pulse.level * 1.2 + _pulse.kick * 4);
    final time = _time;
    final levels = [
      energy(data, 0, 0.25),
      energy(data, 0.25, 0.625),
      energy(data, 0.625, 1),
    ];
    final colors = [AppTheme.primary, AppTheme.accent, AppTheme.primaryLight];

    for (var layer = 0; layer < 3; layer++) {
      final level = levels[layer];
      // Altura del agua y tamaño del oleaje.
      final base = size.height * (0.86 - 0.55 * level - 0.07 * layer);
      final amplitude = size.height * (0.012 + 0.10 * level) * (1 + _pulse.kick * 0.7);
      final waves = 1.0 + layer * 0.6;
      final phase = time * (1.1 + layer * 0.55) + layer * 2.0;

      double heightAt(double x) {
        final t = x / size.width * 2 * pi;
        return base +
            amplitude *
                (0.7 * sin(t * waves + phase) +
                    0.3 * sin(t * waves * 2.3 - phase * 1.4));
      }

      final path = Path()
        ..moveTo(0, size.height)
        ..lineTo(0, heightAt(0));
      for (var x = 6.0; x < size.width; x += 6) {
        path.lineTo(x, heightAt(x));
      }
      path
        ..lineTo(size.width, heightAt(size.width))
        ..lineTo(size.width, size.height)
        ..close();

      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors[layer].withValues(alpha: 0.65),
            colors[layer].withValues(alpha: 0.12),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawPath(path, paint);
    }
  }
}
