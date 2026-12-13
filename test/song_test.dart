import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Song se crea con los campos requeridos', () {
    final song = Song(
      id: '1',
      title: 'Test',
      artist: 'Artist',
      data: 'assets/audio/test.mp3',
      durationMs: 180000,
      dateAdded: DateTime(2026),
    );
    expect(song.title, 'Test');
    expect(song.artist, 'Artist');
    expect(song.durationMs, 180000);
  });

  test('Song copyWith modifica solo los campos indicados', () {
    final original = Song(
      id: '1',
      title: 'A',
      artist: 'B',
      data: 'path',
      durationMs: 100,
      dateAdded: DateTime(2026),
    );
    final modified = original.copyWith(title: 'C');
    expect(modified.title, 'C');
    expect(modified.artist, 'B');
    expect(modified.id, '1');
  });

  test('Song equality por id', () {
    final a = Song(
        id: '1',
        title: 'A',
        artist: 'B',
        data: 'x',
        durationMs: 1,
        dateAdded: DateTime(2026));
    final b = Song(
        id: '1',
        title: 'Z',
        artist: 'Y',
        data: 'w',
        durationMs: 2,
        dateAdded: DateTime(2026));
    expect(a == b, true);
  });
}
