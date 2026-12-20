import 'dart:math';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "VU clásico": dos agujas analógicas (L y R) que bailan con el
/// volumen, como el medidor de un amplificador antiguo. El FFT no trae L/R,
/// así que las dos siguen la misma energía con inercias distintas (la derecha
/// va más tardía).
///
/// El arco de la esfera se dibuja en la mitad superior, donde barre la aguja.
class VuStyle extends VisualizerStyle {
  @override
  String get name => 'VU clásico';

  final Stopwatch _clock = Stopwatch()..start();
  int _lastUs = 0;
  double _left = 0;
  double _right = 0;

  /// Posición de la aguja (0 = caída a la izquierda, 0.5 = centro, 1 =
  /// derecha), limitada al barrido real de un VU (±~50°).
  static double needleT(double value) => 0.22 + 0.56 * value.clamp(0.0, 1.0);

  /// Ángulo de la aguja en radianes desde la vertical hacia arriba:
  /// −52° a la izquierda (tope) … +47° a la derecha (tope).
  static double needleAngle(double t) =>
      (-52 + (t - 0.22) * (99 / 0.56)) * pi / 180;

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    // Inercias: L rápida, R tardía.
    final now = _clock.elapsedMicroseconds;
    final dt = ((now - _lastUs) / 1e6).clamp(0.0, 0.1);
    _lastUs = now;
    final overall = LiquidStyle.energy(data, 0, 1);
    _left += (overall - _left) * (dt * 9).clamp(0.0, 1.0);
    _right += (overall - _right) * (dt * 4.5).clamp(0.0, 1.0);
    final targets = [_left, _right];
    const labels = ['L', 'R'];

    // Etiquetas: una sola escala para las dos esferas.
    final font = (size.height * 0.16).clamp(6.5, 11.0);
    final labelH = font * 1.35;
    final areaH = size.height - labelH;
    final gap = min(size.width * 0.07, 26.0);

    // Radio de la media esfera: dos veces 2·r más el hueco caben en el ancho
    // y la altura de la zona de ondas.
    final r = min((size.width - gap) / 4, areaH * 0.46);
    if (r < 2 || areaH < 4) return;
    final py = (areaH + r) / 2; // pivote (base de la esfera)
    final startX = (size.width - (4 * r + gap)) / 2;

    for (var i = 0; i < 2; i++) {
      final cx = startX + r + i * (2 * r + gap);
      final center = Offset(cx, py);

      final face = Rect.fromCircle(center: center, radius: r);

      // Luz azul de fondo recortada a la media esfera (como el boceto).
      canvas.save();
      final dome = Path()
        ..moveTo(cx - r, py)
        ..arcTo(face, pi, pi, false)
        ..close();
      canvas.clipPath(dome);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, 1.05),
            radius: 1.2,
            stops: const [0, 0.72],
            colors: [
              AppTheme.primary.withValues(alpha: 0.22),
              AppTheme.primary.withValues(alpha: 0),
            ],
          ).createShader(face),
      );
      canvas.restore();

      // Arco de la esfera (mitad superior).
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        pi,
        pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (r * 0.05).clamp(1.4, 2.4)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.22),
      );

      // Aguja con inercia (brillo + trazo fino) hacia el arco.
      final t = needleT(targets[i]);
      final a = needleAngle(t);
      final dir = Offset(sin(a), -cos(a));
      final needleColor =
          Color.lerp(AppTheme.primaryLight, AppTheme.accent, t) ??
              AppTheme.accent;
      canvas.drawLine(
        center,
        center + dir * (r * 0.86),
        Paint()
          ..strokeWidth = (r * 0.14).clamp(2.5, 6.0)
          ..strokeCap = StrokeCap.round
          ..color = needleColor.withValues(alpha: 0.18),
      );
      canvas.drawLine(
        center,
        center + dir * (r * 0.78),
        Paint()
          ..strokeWidth = (r * 0.06).clamp(1.6, 2.8)
          ..strokeCap = StrokeCap.round
          ..color = needleColor,
      );

      // Pivote de la aguja.
      final piv = (r * 0.1).clamp(1.8, 4.6);
      canvas.drawCircle(
        center,
        piv,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        center,
        piv * 0.45,
        Paint()..color = AppTheme.primary,
      );

      // Etiqueta del canal.
      final label = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: font,
            fontWeight: FontWeight.w700,
            letterSpacing: font * 0.1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(cx - label.width / 2, size.height - label.height - 1),
      );
    }
  }
}
