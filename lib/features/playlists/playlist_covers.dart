import 'dart:async';
import 'dart:convert';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Carátulas elegidas por el usuario para sus playlists.
///
/// Mismo mecanismo que las carátulas de canción (`custom_covers.dart`): la
/// imagen se copia al almacenamiento PRIVADO con `FileActions.pickImage()` y
/// aquí solo se guarda la ruta por id de playlist. Clave de preferencias:
/// `playlists.covers`, un JSON `{idDePlaylist: rutaDeArchivo}`.
class PlaylistCoversNotifier extends StateNotifier<Map<String, String>> {
  PlaylistCoversNotifier(this._prefs) : super(const {}) {
    unawaited(_load());
  }

  static const String prefKey = 'playlists.covers';

  final AppPreferences _prefs;

  /// true = el usuario ya guardó una carátula: no se pisa con lo guardado.
  bool _touched = false;

  Future<void> _load() async {
    final raw = await _prefs.getString(prefKey);
    if (raw == null || !mounted) return;
    try {
      final loaded = Map<String, String>.from(jsonDecode(raw) as Map);
      if (_touched) loaded.addAll(state);
      state = loaded;
    } catch (_) {
      // Preferencia corrupta: se ignora y las playlists quedan con su icono.
    }
  }

  Future<void> _save() async {
    await _prefs.setString(prefKey, jsonEncode(state));
  }

  /// Guarda [path] como carátula de la playlist [playlistId].
  Future<void> setCover(int playlistId, String path) async {
    if (path.isEmpty) return;
    _touched = true;
    state = {...state, '$playlistId': path};
    await _save();
  }

  /// Quita la carátula: la playlist vuelve a su icono degradado.
  Future<void> removeCover(int playlistId) async {
    final key = '$playlistId';
    if (!state.containsKey(key)) return;
    _touched = true;
    final next = Map<String, String>.of(state)..remove(key);
    state = next;
    await _save();
  }
}

final playlistCoversProvider =
    StateNotifierProvider<PlaylistCoversNotifier, Map<String, String>>((ref) {
  return PlaylistCoversNotifier(ref.read(appPreferencesProvider));
});
