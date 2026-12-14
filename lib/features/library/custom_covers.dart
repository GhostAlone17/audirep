import 'dart:async';
import 'dart:convert';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Carátulas elegidas por el usuario.
///
/// La imagen se copia al almacenamiento PRIVADO de AudiRep (la copia la hace
/// `FileActions.kt`), así que no depende de permisos del sistema ni se pierde
/// si cambia el permiso del selector. Aquí solo se guarda la ruta por id de
/// canción, en una sola entrada de preferencias.
class CustomCoversNotifier extends StateNotifier<Map<String, String>> {
  CustomCoversNotifier(this._prefs) : super(const {}) {
    unawaited(_load());
  }

  /// Clave en preferencias: un JSON `{idDeCanción: rutaDeArchivo}`.
  static const String prefKey = 'library.covers';

  final AppPreferences _prefs;

  /// true = el usuario ya guardó una carátula: no se pisa con lo guardado.
  bool _touched = false;

  Future<void> _load() async {
    final raw = await _prefs.getString(prefKey);
    if (raw == null || !mounted) return;
    try {
      final loaded = Map<String, String>.from(jsonDecode(raw) as Map);
      // Si el usuario guardó una antes de que termine la lectura, lo suyo gana.
      if (_touched) loaded.addAll(state);
      state = loaded;
    } catch (_) {
      // Preferencia corrupta: se ignora y se quedan las carátulas embebidas.
    }
  }

  Future<void> _save() async {
    await _prefs.setString(prefKey, jsonEncode(state));
  }

  /// Guarda [path] como carátula de [songId] (reemplaza la anterior).
  Future<void> setCover(String songId, String path) async {
    if (songId.isEmpty || path.isEmpty) return;
    _touched = true;
    state = {...state, songId: path};
    await _save();
  }

  /// Quita la carátula personalizada: vuelve a la del archivo (o al degradado).
  Future<void> removeCover(String songId) async {
    if (!state.containsKey(songId)) return;
    _touched = true;
    final next = Map<String, String>.of(state)..remove(songId);
    state = next;
    await _save();
  }
}

final customCoversProvider =
    StateNotifierProvider<CustomCoversNotifier, Map<String, String>>((ref) {
  return CustomCoversNotifier(ref.read(appPreferencesProvider));
});
