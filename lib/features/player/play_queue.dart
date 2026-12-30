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
  List<int> _indices = const [];
  List<int> get _order => _indices;
  set _order(List<int> value) {
    _indices = value;
    _playOrder = null;
  }

  List<Song>? _playOrder;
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

  /// Posición de la canción actual dentro del orden en que suenan.
  int get position => _position;

  /// Las canciones en el orden en que van a sonar (respeta aleatorio y los
  /// cambios hechos a mano). No se puede modificar, y es la misma lista
  /// mientras el orden no cambie (así se detecta un cambio sin recorrerla).
  List<Song> get playOrder =>
      _playOrder ??= List<Song>.unmodifiable([for (final i in _order) _songs[i]]);

  /// Cuántas quedan después de la que suena.
  int get upcomingCount => isEmpty ? 0 : _order.length - _position - 1;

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

  /// Agrega [songs] al FINAL de la cola sin cambiar la que suena ahora ni el
  /// orden aleatorio ya barajado: se reproducirán en el orden en que llegan,
  /// después de todo lo que había. Devuelve cuántas entraron.
  ///
  /// Si la cola estaba vacía, la primera canción agregada pasa a ser la que
  /// suena (así "agregar a la cola" con el reproductor apagado arranca la
  /// música en vez de acumular invisible).
  int enqueue(List<Song> songs) {
    if (songs.isEmpty) return 0;
    if (isEmpty) {
      _songs = List<Song>.of(songs);
      _buildOrder(0);
      return songs.length;
    }
    final base = _songs.length;
    _songs = [..._songs, ...songs];
    _order = [..._order, ...List<int>.generate(songs.length, (i) => base + i)];
    return songs.length;
  }

  /// Mueve una canción PENDIENTE a otra posición dentro de lo que falta por
  /// sonar. [from] y [to] son posiciones del orden de reproducción
  /// ([playOrder]); [to] es donde queda ya movida. No toca la lista original
  /// ([songs]) ni la canción actual. Devuelve false si no se pudo.
  bool moveUpcoming(int from, int to) {
    if (isEmpty || from == to) return false;
    final first = _position + 1;
    if (from < first || to < first) return false;
    if (from >= _order.length || to >= _order.length) return false;
    final next = List<int>.of(_order);
    next.insert(to, next.removeAt(from));
    _order = next;
    return true;
  }

  /// Salta a una posición del orden de reproducción (tocar una canción de la
  /// cola). Mantiene el orden tal como está. Devuelve la canción, o null si
  /// la posición no existe.
  Song? jumpTo(int position) {
    if (position < 0 || position >= _order.length) return null;
    _position = position;
    return current;
  }

  /// Recupera una cola guardada: [inOrder] ya viene en el orden de
  /// reproducción, así que no se vuelve a barajar.
  void restore(List<Song> inOrder, int position) {
    if (position < 0 || position >= inOrder.length) return;
    _songs = List<Song>.of(inOrder);
    _order = List<int>.generate(inOrder.length, (i) => i);
    _position = position;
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

  /// Próximas [count] canciones en el orden en que van a sonar (respeta el
  /// aleatorio y, con "repetir todo", la vuelta de la lista). Las usa el
  /// widget de pantalla de inicio para la sección "A continuación".
  List<Song> upcoming(int count) {
    if (isEmpty || count <= 0) return const [];
    final out = <Song>[];
    var pos = _position + 1;
    while (out.length < count && pos < _order.length) {
      out.add(_songs[_order[pos]]);
      pos++;
    }
    if (out.length < count && repeat == RepeatSetting.all) {
      for (var i = 0; i < _order.length && out.length < count; i++) {
        if (i == _position) continue; // la que suena no se lista dos veces
        out.add(_songs[_order[i]]);
      }
    }
    return out;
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
