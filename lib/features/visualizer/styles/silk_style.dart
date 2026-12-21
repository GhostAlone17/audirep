import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Seda": cinta de luz que fluye por el centro con destellos que
/// recorren su trazo.
class SilkStyle extends VisualizerStyle {
  @override
  String get name => 'Seda';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  final Pulse _pulse = Pulse();
  double _time = 0;

  /// Número de destellos que recorren la cinta.
  static const int sparkCount = 3;

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.length < 2 || size.isEmpty) return;

    _pulse.update(data);
    _time += _pulse.dt * (0.6 + _pulse.level * 0.8 + _pulse.kick * 2);
    final time = _time;
    final centerY = size.height / 2;
    final amplitude = size.height * 0.4;

    final step = size.width / (data.length - 1);

    // Cinta: espectro con media móvil (3 vecinos) para que fluya suave y con
    // signo alternado, así cruza el centro como una cinta.
    final points = <Offset>[];
    for (var i = 0; i < data.length; i++) {
      var sum = 0.0;
      var n = 0;
      for (var j = i - 1; j <= i + 1; j++) {
        if (j >= 0 && j < data.length) {
          sum += data[j].clamp(0.0, 1.0);
          n++;
        }
      }
      final v = sum / n;
      final sign = i.isEven ? 1 : -1;
      points.add(Offset(i * step, centerY - sign * v * amplitude * (0.8 + 0.3 * _pulse.kick)));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final midX = (a.dx + b.dx) / 2;
      path.cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
    }

    // Cinta ancha tenue + hilo brillante encima (mismo trazo).
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = AppTheme.primaryLight.withValues(alpha: 0.16),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = AppTheme.primaryLight.withValues(alpha: 0.92),
    );

    // Destellos que recorren el trazo de izquierda a derecha.
    for (var k = 0; k < sparkCount; k++) {
      final t = (time * 0.28 + k / sparkCount) % 1.0;
      final x = t * size.width;
      final idx = (x / step).floor().clamp(0, points.length - 1);
      final p = points[idx];
      canvas.drawCircle(
        p,
        6,
        Paint()..color = AppTheme.accent.withValues(alpha: 0.26),
      );
      canvas.drawCircle(
        p,
        2.4,
        Paint()..color = AppTheme.accent.withValues(alpha: 0.95),
      );
    }
  }
}
