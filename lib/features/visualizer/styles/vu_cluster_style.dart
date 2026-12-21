import 'dart:math';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/features/visualizer/styles/vu_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Tablero clásico": clúster de tablero con cuatro medidores redondos —
/// dos grandes centrales (L y R) y dos pequeños en los extremos (graves y
/// agudos), con escala de 240°, zona roja y agujas con inercias distintas.
///
/// Es la variante de 4 agujas del VU clásico. El FFT no trae canales: L y R
/// siguen la misma energía general con inercias distintas (la derecha va más
/// tardía) y los extremos usan bandas reales del espectro — graves pesados y
/// lentos, agudos rápidos y saltarines — para que el tablero nunca se mueva
/// todo a la vez.
class VuClusterStyle extends VisualizerStyle {
  @override
  String get name => 'Tablero clásico';

  final Pulse _pulse = Pulse();
  // Medios, RPM (golpes), intensidad (pesada) y agudos.
  final List<Spring> _needles = [
    Spring(24, 0.5),
    Spring(30, 0.4),
    Spring(18, 0.6),
    Spring(34, 0.45),
  ];

  @override
  bool get isAnimating => _needles.any((n) => n.moving);

  /// Los medidores bailan con el dato procesado (rango estirado + golpe).
  @override
  bool get enhancedRhythm => true;

  @override
  void onActivated() => _pulse.syncBeats();

  /// Inicio del barrido del tablero: 150° en coordenadas de lienzo (esquina
  /// inferior izquierda), de donde gira 240° pasando por arriba.
  static const double _arcStart = 5 * pi / 6;

  /// Barrido completo del tablero (240°).
  static const double _arcSweep = 4 * pi / 3;

  /// Empieza la zona roja (el último 28 % de la escala, que la aguja alcanza
  /// al llegar a su tope).
  static const double _redFrom = 0.72;

  /// Anchos de celda del clúster, en unidades proporcionales:
  /// [GRAVES] [L] [R] [AGUDOS] → 0.62 + 1 + 1 + 0.62 + 3 huecos de 0.16.
  static const double _totalUnits = 3.72;

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    _pulse.update(data);
    if (_pulse.beat) {
      _needles[1].velocity += 5;
      _needles[2].velocity += 2;
    }
    final goals = [
      _pulse.mid * 1.2,
      _pulse.bass * 0.9,
      _pulse.level * 0.9,
      _pulse.high * 1.4,
    ];
    final targets = [
      for (var i = 0; i < 4; i++) _needles[i].step(goals[i], _pulse.dt),
    ];
    const labels = ['MEDIOS', 'RPM', 'INTENS.', 'AGUDOS'];

    final unit = size.width / _totalUnits;
    final cellWs = [unit * 0.62, unit, unit, unit * 0.62];
    const gap = 0.16;

    // Etiqueta: una sola escala para las cuatro, limitada por el ancho de
    // celda y por la altura de la zona de ondas.
    final font = (min(unit * 0.12, size.height * 0.16)).clamp(6.5, 11.0);
    final labelH = font * 1.35;
    final rMax = (size.height - labelH) * 0.5 - 1;
    final cy = (size.height - labelH) * 0.5;

    var x = 0.0;
    for (var m = 0; m < 4; m++) {
      final cellW = cellWs[m];
      final cx = x + cellW / 2;
      x += cellW + gap * unit;
      final r = min(cellW * 0.44, rMax);
      if (r < 2) continue;
      final center = Offset(cx, cy);

      // Luz de fondo de la esfera (como el boceto: azul desde abajo).
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, 1.05),
            radius: 1.15,
            stops: const [0, 0.72],
            colors: [
              AppTheme.primary.withValues(alpha: 0.24),
              AppTheme.primary.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );

      // Bisel de la esfera.
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (r * 0.055).clamp(1.4, 2.4)
          ..color = Colors.white.withValues(alpha: 0.22),
      );

      final face = Rect.fromCircle(center: center, radius: r);

      // Escala de 240° (blanca) y zona roja en el tercio superior derecho.
      canvas.drawArc(
        face,
        _arcStart,
        _arcSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (r * 0.05).clamp(1.2, 2.2)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.18),
      );
      canvas.drawArc(
        face,
        _arcStart + _arcSweep * _redFrom,
        _arcSweep * (1 - _redFrom),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (r * 0.07).clamp(1.6, 3.0)
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFF5B5B).withValues(alpha: 0.92),
      );

      // Nueve divisiones (la central, más marcada).
      final tickW = (r * 0.036).clamp(1.0, 1.8);
      for (var s = 0; s <= 8; s++) {
        final a = _arcStart + _arcSweep * s / 8;
        final mid = s == 4;
        final inner = r - r * (mid ? 0.245 : 0.16);
        final dir = Offset(cos(a), sin(a));
        canvas.drawLine(
          center + dir * inner,
          center + dir * r,
          Paint()
            ..strokeWidth = mid ? tickW * 1.4 : tickW
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: mid ? 0.5 : 0.34),
        );
      }

      // Aguja con inercia (brillo + trazo fino). Comparte el barrido del VU.
      final t = VuStyle.needleT(targets[m]);
      final a = _arcStart + _arcSweep * t;
      final dir = Offset(cos(a), sin(a));
      final needleColor =
          Color.lerp(AppTheme.primaryLight, AppTheme.accent, t) ??
              AppTheme.accent;
      canvas.drawLine(
        center,
        center + dir * (r * 0.9),
        Paint()
          ..strokeWidth = (r * 0.15).clamp(3.0, 7.0)
          ..strokeCap = StrokeCap.round
          ..color = needleColor.withValues(alpha: 0.2),
      );
      canvas.drawLine(
        center,
        center + dir * (r * 0.81),
        Paint()
          ..strokeWidth = (r * 0.065).clamp(1.8, 3.0)
          ..strokeCap = StrokeCap.round
          ..color = needleColor,
      );

      // Marca de pico que cae despacio.
      final pa = _arcStart + _arcSweep * VuStyle.needleT(_needles[m].peak);
      canvas.drawCircle(
        center + Offset(cos(pa), sin(pa)) * r,
        (r * 0.05).clamp(1.0, 2.5),
        Paint()..color = Colors.white,
      );

      // Pivote de la aguja.
      final piv = (r * 0.11).clamp(1.8, 4.8);
      canvas.drawCircle(
        center,
        piv,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        center,
        piv * 0.44,
        Paint()..color = AppTheme.primary,
      );

      // Etiqueta del medidor.
      final label = TextPainter(
        text: TextSpan(
          text: labels[m],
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
