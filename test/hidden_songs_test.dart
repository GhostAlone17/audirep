import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/hidden_songs.dart';
import 'package:flutter_test/flutter_test.dart';

Song _song(String id) => Song(
      id: id,
      title: 'Canción $id',
      artist: 'Artista',
      data: '/music/$id.mp3',
      durationMs: 1000,
      dateAdded: DateTime(2026),
    );

void main() {
  test('Sin nada oculto devuelve la MISMA lista (evita repintar la UI)', () {
    final songs = [_song('1'), _song('2')];
    final out = filterHidden(songs, const {});
    expect(identical(out, songs), isTrue);
  });

  test('Quita solo las que están ocultas y conserva el orden', () {
    final songs = [_song('1'), _song('2'), _song('3')];
    final out = filterHidden(songs, {'2'});
    expect(out.map((s) => s.id), ['1', '3']);
  });

  test('Ocultar y restaurar devuelve la biblioteca original', () async {
    final notifier = HiddenSongsNotifier(_FakePreferences());
    await notifier.hide(['1', '3']);
    expect(notifier.state, {'1', '3'});

    await notifier.restore(['1']);
    expect(notifier.state, {'3'});

    await notifier.restore(['3']);
    expect(notifier.state, isEmpty);
  });

  test('Ocultar una lista vacía no cambia nada', () async {
    final notifier = HiddenSongsNotifier(_FakePreferences());
    await notifier.hide(const []);
    expect(notifier.state, isEmpty);
  });

  test('Los ids ocultos se guardan y se recuperan al volver a leer', () async {
    final prefs = _FakePreferences();
    final first = HiddenSongsNotifier(prefs);
    await first.hide(['7', '8']);
    await Future<void>.delayed(Duration.zero);

    final second = HiddenSongsNotifier(prefs);
    await Future<void>.delayed(Duration.zero);
    expect(second.state, {'7', '8'});
  });
}

/// Preferencias en memoria: no toca el disco ni path_provider, así el test
/// corre sin dispositivo.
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
