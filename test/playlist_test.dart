import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PlaylistInfo se crea correctamente', () {
    final playlist = PlaylistInfo(
      id: 1,
      name: 'Mi Playlist',
      description: 'Descripción de prueba',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      songCount: 5,
    );

    expect(playlist.id, 1);
    expect(playlist.name, 'Mi Playlist');
    expect(playlist.description, 'Descripción de prueba');
    expect(playlist.songCount, 5);
  });

  test('PlaylistInfo sin descripción', () {
    final playlist = PlaylistInfo(
      id: 2,
      name: 'Playlist 2',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    expect(playlist.description, isNull);
    expect(playlist.songCount, 0);
  });
}
