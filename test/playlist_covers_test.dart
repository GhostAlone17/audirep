import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/features/playlists/playlist_covers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Guardar y quitar carátulas de una playlist', () async {
    final notifier = PlaylistCoversNotifier(_FakePreferences());

    await notifier.setCover(3, '/covers/portada.jpg');
    expect(notifier.state, {'3': '/covers/portada.jpg'});

    await notifier.removeCover(3);
    expect(notifier.state, isEmpty);
  });

  test('Quitar una carátula que no existe no cambia nada', () async {
    final notifier = PlaylistCoversNotifier(_FakePreferences());
    await notifier.removeCover(99);
    expect(notifier.state, isEmpty);
  });

  test('Las carátulas de distintas playlists no se pisan', () async {
    final notifier = PlaylistCoversNotifier(_FakePreferences());
    await notifier.setCover(1, '/covers/a.jpg');
    await notifier.setCover(2, '/covers/b.jpg');
    expect(notifier.state, {'1': '/covers/a.jpg', '2': '/covers/b.jpg'});

    await notifier.removeCover(1);
    expect(notifier.state, {'2': '/covers/b.jpg'});
  });

  test('Se guardan y se recuperan al volver a leer', () async {
    final prefs = _FakePreferences();
    final first = PlaylistCoversNotifier(prefs);
    await first.setCover(5, '/covers/una.jpg');
    await Future<void>.delayed(Duration.zero);

    final second = PlaylistCoversNotifier(prefs);
    await Future<void>.delayed(Duration.zero);
    expect(second.state, {'5': '/covers/una.jpg'});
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
