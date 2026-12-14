import 'dart:async';
import 'dart:convert';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Canciones "quitadas de la biblioteca": desaparecen de todas las listas pero
/// el archivo sigue en el dispositivo y la canción puede volver con
/// [HiddenSongsNotifier.restore].
///
/// Es una lista de ids en preferencias: no toca la base de datos ni el
/// MediaStore, así que "quitar" es instantáneo y no destructivo.
class HiddenSongsNotifier extends StateNotifier<Set<String>> {
  HiddenSongsNotifier(this._prefs) : super(const {}) {
    unawaited(_load());
  }

  /// Clave en preferencias; `AppPreferences` es un JSON local.
  static const String prefKey = 'library.hidden';

  final AppPreferences _prefs;

  /// true = el usuario ya tocó la lista: no se pisa con lo que venga guardado.
  bool _touched = false;

  Future<void> _load() async {
    final raw = await _prefs.getString(prefKey);
    if (raw == null || !mounted || _touched) return;
    try {
      final ids = (jsonDecode(raw) as List).cast<String>();
      if (ids.isNotEmpty) state = ids.toSet();
    } catch (_) {
      // Preferencia corrupta: se ignora y se queda la biblioteca completa.
    }
  }

  Future<void> _save() async {
    await _prefs.setString(prefKey, jsonEncode(state.toList()));
  }

  /// Quita [ids] de la biblioteca.
  Future<void> hide(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    _touched = true;
    state = {...state, ...ids};
    await _save();
  }

  /// Devuelve [ids] a la biblioteca.
  Future<void> restore(Iterable<String> ids) async {
    if (ids.isEmpty || state.isEmpty) return;
    _touched = true;
    final next = Set<String>.of(state)..removeAll(ids);
    state = next;
    await _save();
  }
}

final hiddenSongsProvider =
    StateNotifierProvider<HiddenSongsNotifier, Set<String>>((ref) {
  return HiddenSongsNotifier(ref.read(appPreferencesProvider));
});

/// Quita de [songs] las que estén en [hidden]. Devuelve la MISMA lista si no
/// hay nada oculto, para no reconstruir toda la UI en el caso normal.
List<Song> filterHidden(List<Song> songs, Set<String> hidden) {
  if (hidden.isEmpty) return songs;
  return [for (final s in songs) if (!hidden.contains(s.id)) s];
}
