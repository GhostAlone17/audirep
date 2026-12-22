import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/features/favorites/favorites_sort.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Sin nada guardado empieza por título ascendente', () async {
    final notifier = FavoritesSortNotifier(_FakePreferences());
    await Future<void>.delayed(Duration.zero);
    expect(notifier.state, SortOrder.titleAsc);
  });

  test('El orden elegido queda guardado y se recupera al volver', () async {
    final prefs = _FakePreferences();
    final first = FavoritesSortNotifier(prefs);
    await first.select(SortOrder.dateNewest);
    await Future<void>.delayed(Duration.zero);

    // Otro objeto = salir de la sección y volver (o reiniciar la app).
    final second = FavoritesSortNotifier(prefs);
    await Future<void>.delayed(Duration.zero);
    expect(second.state, SortOrder.dateNewest);
  });

  test('También se guarda la dirección (ascendente/descendente)', () async {
    final prefs = _FakePreferences();
    final notifier = FavoritesSortNotifier(prefs);
    await notifier.select(SortOrder.durationLong);
    await Future<void>.delayed(Duration.zero);

    final again = FavoritesSortNotifier(prefs);
    await Future<void>.delayed(Duration.zero);
    expect(again.state, SortOrder.durationLong);
  });

  test('Un nombre corrupto en preferencias no rompe (vuelve al valor por defecto)',
      () async {
    final prefs = _FakePreferences();
    await prefs.setString(FavoritesSortNotifier.prefKey, 'estoNoExiste');

    final notifier = FavoritesSortNotifier(prefs);
    await Future<void>.delayed(Duration.zero);
    expect(notifier.state, SortOrder.titleAsc);
  });
}

/// Preferencias en memoria: no toca el disco ni path_provider.
class _FakePreferences implements AppPreferences {
  final Map<String, String> _data = {};
  final Map<String, bool> _bools = {};

  @override
  Future<String?> getString(String key) async => _data[key];

  @override
  Future<void> setString(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<bool?> getBool(String key) async => _bools[key];

  @override
  Future<void> setBool(String key, bool value) async {
    _bools[key] = value;
  }
}
