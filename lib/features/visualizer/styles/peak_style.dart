import 'dart:math';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Picos": barritas con capuchones flotantes que marcan el máximo y
/// caen lentamente, como los medidores de pico del equipo de sonido.
class PeakStyle extends VisualizerStyle {
  @override
  String get name => 'Picos';

  /// Si es null se usa el color del tema.
  final Color? color;
  final double spacing;

  PeakStyle({this.color, this.spacing = 3.0});

  /// Velocidad de caída del capuchón (unidades por segundo).
  static const double decayPerSecond = 0.35;

  final Stopwatch _clock = Stopwatch()..start();
  int _lastUs = 0;
  List<double> _peaks = List.filled(0, 0);

  /// Próximo valor del capuchón: sube al instante con el dato y baja con el
  /// tiempo. Nunca sube solo.
  static double nextPeak(double peak, double value, double dt) =>
      max(value, peak - decayPerSecond * dt);

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    final now = _clock.elapsedMicroseconds;
    final dt = ((now - _lastUs) / 1e6).clamp(0.0, 0.1);
    _lastUs = now;
    if (_peaks.length != data.length) _peaks = List.filled(data.length, 0);

    final count = data.length;
    final barWidth = (size.width - spacing * (count - 1)) / count;
    if (barWidth <= 0) return;
    const idleHeight = 3.0;
    final usable = size.height - idleHeight;
    if (usable <= 0) return;
    final base = color ?? AppTheme.primary;
    final barPaint = Paint()..color = base.withValues(alpha: 0.85);

    for (var i = 0; i < count; i++) {
      final value = data[i].clamp(0.0, 1.0);
      _peaks[i] = nextPeak(_peaks[i], value, dt);

      final x = i * (barWidth + spacing);
      final height = idleHeight + usable * value;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - height, barWidth, height),
          Radius.circular(barWidth < 6 ? 1.5 : 3),
        ),
        barPaint,
      );

      // Capuchón: halo + línea sólida en el máximo.
      final capY = size.height - (idleHeight + usable * _peaks[i]);
      canvas.drawLine(
        Offset(x, capY),
        Offset(x + barWidth, capY),
        Paint()
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.accent.withValues(alpha: 0.22),
      );
      canvas.drawLine(
        Offset(x, capY),
        Offset(x + barWidth, capY),
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.accent.withValues(alpha: 0.95),
      );
    }
  }
}
