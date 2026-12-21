import 'dart:math';

import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';

/// Lectura musical del espectro: rango autoajustado, zonas y golpes.
class Pulse {
  final Stopwatch _clock = Stopwatch()..start();
  int _lastUs = 0;
  double _hi = 0.5, _lo = 0.2, _avgBass = 0, _prevBass = 0, _cool = 0;

  double dt = 0, level = 0, bass = 0, mid = 0, high = 0;

  /// 1 en el golpe y cae a 0 en ~0,3 s.
  double kick = 0;
  bool beat = false;

  void update(List<double> data) {
    final now = _clock.elapsedMicroseconds;
    dt = ((now - _lastUs) / 1e6).clamp(0.0, 0.05);
    _lastUs = now;
    final e = LiquidStyle.energy(data, 0, 1);
    bass = LiquidStyle.energy(data, 0, 0.25);
    mid = LiquidStyle.energy(data, 0.25, 0.68);
    high = LiquidStyle.energy(data, 0.68, 1);

    _hi = max(e, _hi - dt * 0.06);
    _lo = min(e, _lo + dt * 0.04);
    final ranged = (e - _lo) / max(0.15, _hi - _lo);
    level = (0.65 * ranged + 0.35 * e).clamp(0.0, 1.0);

    _cool -= dt;
    beat = _cool <= 0 && bass > _prevBass && bass - _avgBass > 0.1;
    if (beat) _cool = 0.22;
    kick = beat ? 1 : max(0.0, kick - dt * 3.5);
    _prevBass = bass;
    _avgBass += (bass - _avgBass) * (dt * 4).clamp(0.0, 1.0);
  }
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
