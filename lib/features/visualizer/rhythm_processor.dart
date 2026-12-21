import 'dart:math';

/// Convierte cada captura del espectro en una señal con pulso: estira el rango
/// de cada banda y detecta golpes comparando con lo ocurrido hace un momento.
class RhythmProcessor {
  /// Contador global de golpes; cada estilo compara con el último que vio.
  static int beats = 0;

  /// true cuando los golpes los marca el análisis de la canción.
  static bool external = false;
  int _seenExternal = beats;

  final List<double> _floor = [], _ceil = [], _prev = [], _flux = [];
  double _punch = 0;
  int _since = 0;

  List<double> process(List<double> raw) {
    if (raw.isEmpty) return raw;
    if (_prev.length != raw.length) {
      _floor
        ..clear()
        ..addAll(raw);
      _ceil
        ..clear()
        ..addAll(raw);
      _prev
        ..clear()
        ..addAll(raw);
    }

    // Cuánto subió la energía desde la captura anterior (graves pesan doble).
    var flux = 0.0;
    for (var i = 0; i < raw.length; i++) {
      final rise = max(0.0, raw[i] - _prev[i]);
      flux += i < raw.length ~/ 4 ? rise * 2 : rise;
      _prev[i] = raw[i];
    }
    flux /= raw.length;

    var mean = 0.0, variance = 0.0;
    for (final f in _flux) {
      mean += f / _flux.length;
    }
    for (final f in _flux) {
      variance += (f - mean) * (f - mean) / _flux.length;
    }
    _since++;
    final onset = external
        ? beats != _seenExternal
        : _since >= 4 && flux > 0.012 && flux > mean + 1.2 * sqrt(variance);
    _flux.add(flux);
    if (_flux.length > 30) _flux.removeAt(0);
    if (onset) {
      if (!external) beats++;
      _since = 0;
    }
    _seenExternal = beats;
    _punch = onset ? 1 : _punch * 0.6;

    return List<double>.generate(raw.length, (i) {
      final x = raw[i].clamp(0.0, 1.0);
      _ceil[i] = max(x, _ceil[i] - 0.012);
      _floor[i] = min(x, _floor[i] + 0.012);
      final ranged = (x - _floor[i]) / max(0.12, _ceil[i] - _floor[i]);
      // En silencio no se amplifica el ruido.
      final gate = (x * 8).clamp(0.0, 1.0);
      final mixed = (0.25 * x + 0.75 * ranged) * gate;
      return (mixed * (0.7 + 0.45 * _punch)).clamp(0.0, 1.0);
    });
  }
}
