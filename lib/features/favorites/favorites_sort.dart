import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Orden elegido en Favoritos (campo + dirección), guardado en preferencias.
///
/// La biblioteca ya guardaba su orden (`library.sort`); Favoritos se quedaba
/// en `SortOrder.titleAsc` cada vez que se salía de la pestaña o se cerraba
/// la app. Aquí lo mismo: clave `favorites.sort`, el nombre del enum (así
/// también se guarda la dirección ascendente/descendente).
class FavoritesSortNotifier extends StateNotifier<SortOrder> {
  FavoritesSortNotifier(this._prefs) : super(SortOrder.titleAsc) {
    unawaited(_load());
  }

  static const String prefKey = 'favorites.sort';

  final AppPreferences _prefs;

  /// true = el usuario ya eligió un orden mientras se leía el guardado.
  bool _touched = false;

  Future<void> _load() async {
    final raw = await _prefs.getString(prefKey);
    if (raw == null || !mounted) return;
    final parsed = SortOrder.values.asNameMap()[raw];
    if (parsed == null || _touched) return; // dato corrupto o ya elegido
    state = parsed;
  }

  Future<void> select(SortOrder order) async {
    _touched = true;
    state = order;
    await _prefs.setString(prefKey, order.name);
  }
}

final favoritesSortProvider =
    StateNotifierProvider<FavoritesSortNotifier, SortOrder>((ref) {
  return FavoritesSortNotifier(ref.read(appPreferencesProvider));
});
