import 'dart:math';

import 'package:audi_rep/features/visualizer/rhythm_processor.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';

/// Lectura musical del espectro: rango autoajustado, zonas y golpes.
class Pulse {
  final Stopwatch _clock = Stopwatch()..start();
  int _lastUs = 0;
  int _seen = RhythmProcessor.beats;

  double dt = 0, level = 0, bass = 0, mid = 0, high = 0;

  /// 1 en el golpe y cae a 0 en ~0,3 s.
  double kick = 0;
  bool beat = false;

  void update(List<double> data) {
    final now = _clock.elapsedMicroseconds;
    dt = ((now - _lastUs) / 1e6).clamp(0.0, 0.05);
    _lastUs = now;
    // Nivel por zonas del dato recibido (crudo o ya procesado, según el
    // estilo).
    level = LiquidStyle.energy(data, 0, 1);
    bass = LiquidStyle.energy(data, 0, 0.25);
    mid = LiquidStyle.energy(data, 0.25, 0.68);
    high = LiquidStyle.energy(data, 0.68, 1);
    beat = RhythmProcessor.beats != _seen;
    _seen = RhythmProcessor.beats;
    kick = beat ? 1 : max(0.0, kick - dt * 3.5);
  }

  /// Iguala el contador visto al actual: se usa al activar el estilo para no
  /// interpretar como golpe la diferencia acumulada mientras estaba apagado.
  void syncBeats() => _seen = RhythmProcessor.beats;
}

/// Aguja o pieza con masa: sube con fuerza, se pasa un poco y regresa.
class Spring {
  Spring([this.stiffness = 25, this.damping = 0.5]);

  final double stiffness, damping;
  double value = 0, velocity = 0, peak = 0, _target = 0;

  bool get moving =>
      (value - _target).abs() > 0.003 ||
      velocity.abs() > 0.02 ||
      peak - value > 0.003;

  double step(double target, double dt) {
    _target = target.clamp(0.0, 1.0);
    var left = dt;
    while (left > 0) {
      final h = min(left, 1 / 120);
      velocity += (stiffness * stiffness * (_target - value) -
              2 * damping * stiffness * velocity) *
          h;
      value = (value + velocity * h).clamp(0.0, 1.0);
      left -= h;
    }
    peak = max(value, peak - dt * 0.25);
    return value;
  }
}
