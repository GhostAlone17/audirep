import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/folder_groups.dart';
import 'package:flutter_test/flutter_test.dart';

Song _song(String id, String title, String path) => Song(
      id: id,
      title: title,
      artist: 'A',
      data: path,
      durationMs: 1000,
      dateAdded: DateTime(2026, 1, 1),
    );

void main() {
  test('parentFolder obtiene la carpeta contenedora', () {
    expect(parentFolder('/storage/emulated/0/Music/Rock/a.mp3'),
        '/storage/emulated/0/Music/Rock');
    expect(parentFolder('a.mp3'), '/');
    expect(parentFolder('/a.mp3'), '/');
  });

  test('agrupa por carpeta, ordena y cuenta', () {
    final groups = groupSongsByFolder([
      _song('1', 'Zeta', '/storage/emulated/0/Music/Rock/z.mp3'),
      _song('2', 'Alfa', '/storage/emulated/0/Music/Rock/a.mp3'),
      _song('3', 'Beta', '/storage/emulated/0/Download/b.mp3'),
    ]);
    expect(groups, hasLength(2));
    expect(groups[0].name, 'Download'); // ordenadas por nombre
    expect(groups[1].name, 'Rock');
    expect(groups[1].songs.map((s) => s.title).toList(), ['Alfa', 'Zeta']);
  });

  test('misma carpeta con nombre igual en rutas distintas no se mezcla', () {
    final groups = groupSongsByFolder([
      _song('1', 'A', '/storage/emulated/0/Music/x.mp3'),
      _song('2', 'B', '/storage/1234-5678/Music/y.mp3'),
    ]);
    expect(groups, hasLength(2));
  });

  test('displayPath oculta el prefijo interno', () {
    final g = groupSongsByFolder(
        [_song('1', 'A', '/storage/emulated/0/Music/Rock/a.mp3')]).first;
    expect(g.displayPath, 'Almacenamiento interno/Music/Rock');
  });
}
