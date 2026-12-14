import 'dart:math';

import 'package:audi_rep/domain/entities/song.dart';

/// Modo de repetición.
enum RepeatSetting { off, all, one }

/// Cola de reproducción: en orden o aleatoria, con o sin repetición.
///
/// En aleatorio se baraja una sola vez y se recorre esa lista, así ninguna
/// canción se repite antes de que hayan sonado todas. Es Dart puro (sin
/// plugins), por eso se puede probar sin un dispositivo.
class PlayQueue {
  PlayQueue({Random? random}) : _random = random ?? Random();

  final Random _random;

  List<Song> _songs = const [];

  /// Índices de [_songs] en el orden en que van a sonar.
  List<int> _order = const [];
  int _position = -1;
  bool _shuffle = false;

  RepeatSetting repeat = RepeatSetting.off;

  List<Song> get songs => _songs;
  int get length => _songs.length;
  bool get shuffle => _shuffle;
  bool get isEmpty => _position < 0;
  Song? get current => isEmpty ? null : _songs[_order[_position]];

  /// Índice de la canción actual en la lista ORIGINAL (no en la barajada).
  int get currentIndex => isEmpty ? -1 : _order[_position];

  bool get hasNext =>
      !isEmpty &&
      (_position + 1 < _order.length || repeat == RepeatSetting.all);

  /// Define la lista y la canción con la que se empieza ([index] es el de la
  /// lista original). Respeta el modo aleatorio actual.
  void setSongs(List<Song> songs, int index) {
    if (index < 0 || index >= songs.length) return;
    _songs = List<Song>.of(songs);
    _buildOrder(index);
  }

  /// Activa o desactiva el aleatorio sin cambiar la canción que suena.
  void setShuffle(bool value) {
    if (value == _shuffle) return;
    final keep = currentIndex;
    _shuffle = value;
    if (keep >= 0) _buildOrder(keep);
  }

  void clear() {
    _songs = const [];
    _order = const [];
    _position = -1;
  }

  void _buildOrder(int startIndex) {
    final indices = List<int>.generate(_songs.length, (i) => i);
    if (_shuffle) {
      indices.remove(startIndex);
      indices.shuffle(_random);
      _order = [startIndex, ...indices];
      _position = 0;
    } else {
      _order = indices;
      _position = startIndex;
    }
  }

  /// "Siguiente" manual. Devuelve la nueva canción, o null si ya era la
  /// última y no hay repetición de toda la lista.
  Song? next() {
    if (isEmpty) return null;
    if (_position + 1 < _order.length) {
      _position++;
      return current;
    }
    if (repeat == RepeatSetting.all) {
      _wrap();
      return current;
    }
    return null;
  }

  /// "Anterior". Devuelve la canción previa, o null si ya era la primera.
  Song? previous() {
    if (isEmpty) return null;
    if (_position > 0) {
      _position--;
      return current;
    }
    if (repeat == RepeatSetting.all) {
      _position = _order.length - 1;
      return current;
    }
    return null;
  }

  /// Qué sigue cuando una canción termina sola. Con "repetir una" devuelve la
  /// misma canción; null significa que la cola terminó.
  Song? onCompleted() {
    if (isEmpty) return null;
    if (repeat == RepeatSetting.one) return current;
    return next();
  }

  /// Nueva vuelta de la lista (repetir todo).
  void _wrap() {
    if (_shuffle && _songs.length > 1) {
      final last = _order[_position];
      final order = List<int>.generate(_songs.length, (i) => i)
        ..shuffle(_random);
      // Evita que la nueva vuelta empiece con la canción que acaba de sonar.
      if (order.first == last) {
        final end = order.length - 1;
        final tmp = order[0];
        order[0] = order[end];
        order[end] = tmp;
      }
      _order = order;
    }
    _position = 0;
  }
}
