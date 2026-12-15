import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Orden elegido en el detalle de cada playlist (campo + dirección), guardado
/// en preferencias con una clave por playlist (`playlist.sort.<id>`).
///
/// Favoritos ya guardaba su orden en `favorites.sort` (tanda 9); aquí se
/// replica el mismo patrón pero por playlist, para que el orden de "Opening"
/// no se mezcle con el de otra lista: cada una recuerda el suyo propio.
class PlaylistSortNotifier extends StateNotifier<SortOrder> {
  PlaylistSortNotifier(this._prefs, this._playlistId)
      : super(SortOrder.titleAsc) {
    unawaited(_load());
  }

  final AppPreferences _prefs;
  final int _playlistId;

  static String prefKey(int playlistId) => 'playlist.sort.$playlistId';

  /// true = el usuario ya eligió un orden mientras se leía el guardado.
  bool _touched = false;

  Future<void> _load() async {
    final raw = await _prefs.getString(prefKey(_playlistId));
    if (raw == null || !mounted) return;
    final parsed = SortOrder.values.asNameMap()[raw];
    if (parsed == null || _touched) return; // dato corrupto o ya elegido
    state = parsed;
  }

  Future<void> select(SortOrder order) async {
    _touched = true;
    state = order;
    await _prefs.setString(prefKey(_playlistId), order.name);
  }
}

/// Orden por playlist. No se dispone al salir para que, al volver al detalle,
/// la elección siga igual durante la sesión (igual que Favoritos).
final playlistSortProvider = StateNotifierProvider.family<
    PlaylistSortNotifier, SortOrder, int>((ref, playlistId) {
  return PlaylistSortNotifier(ref.read(appPreferencesProvider), playlistId);
});
