import 'dart:math';

/// Suaviza las bandas del espectro entre capturas del sistema.
///
/// Android entrega datos unas 20 veces por segundo; la pantalla dibuja a 60.
/// Cada frame las barras se acercan a la última captura: suben rápido (para
/// que no se sienta retraso) y bajan más despacio. En pausa bajan a reposo.
class SpectrumSmoother {
  SpectrumSmoother([this.length = 32])
      : values = List<double>.filled(length, 0),
        _target = List<double>.filled(length, 0);

  final int length;
  final List<double> values;
  final List<double> _target;

  /// true cuando el dato viene de la canción analizada (llega más seguido y
  /// necesita menos suavizado).
  bool precise = false;
  static const double _attackSeconds = 0.03;
  static const double _releaseSeconds = 0.14;
  static const double _epsilon = 0.002;

  void setTarget(List<double> data) {
    for (var i = 0; i < length; i++) {
      _target[i] = i < data.length ? data[i].clamp(0.0, 1.0) : 0.0;
    }
  }

  /// Vuelve al reposo (pausa o fin de la canción).
  void rest() => _target.fillRange(0, length, 0);

  /// Avanza [dt] segundos. Devuelve false cuando ya no queda nada que animar.
  bool tick(double dt) {
    var moving = false;
    for (var i = 0; i < length; i++) {
      final diff = _target[i] - values[i];
      if (diff.abs() < _epsilon) {
        values[i] = _target[i];
        continue;
      }
      final tau = diff > 0
          ? (precise ? 0.012 : _attackSeconds)
          : (precise ? 0.06 : _releaseSeconds);
      values[i] += diff * (1 - exp(-dt / tau));
      moving = true;
    }
    return moving;
  }
}
