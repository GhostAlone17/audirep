/// Decide cuándo una canción cuenta como reproducida: al haber ESCUCHADO la
/// mitad. Adelantar la barra no suma, así que saltar canciones no cuenta.
class PlayCounter {
  String? _songId;
  Duration _last = Duration.zero;
  Duration _listened = Duration.zero;
  bool _counted = false;

  /// Avances mayores que esto son saltos, no tiempo escuchado.
  static const Duration _maxStep = Duration(seconds: 2);

  /// Se llama con cada posición. Devuelve true una sola vez por escucha.
  bool update({
    required String songId,
    required Duration position,
    required Duration duration,
    required bool playing,
  }) {
    // Canción nueva, o la misma que vuelve a empezar (repetir una).
    final restarted = _counted && position < _maxStep && _last > position + _maxStep;
    if (songId != _songId || restarted) {
      _songId = songId;
      _last = position;
      _listened = Duration.zero;
      _counted = false;
      return false;
    }
    final step = position - _last;
    _last = position;
    if (playing && step > Duration.zero && step <= _maxStep) _listened += step;
    if (_counted || duration <= Duration.zero) return false;
    if (_listened * 2 < duration) return false;
    return _counted = true;
  }
}
