import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/library_filters.dart';
import 'package:flutter_test/flutter_test.dart';

Song song(String id, int seconds, [String folder = '/m']) => Song(
      id: id,
      title: id,
      artist: 'a',
      data: '$folder/$id.mp3',
      durationMs: seconds * 1000,
      dateAdded: DateTime(2026),
    );

void main() {
  final songs = [
    song('corta', 10),
    song('larga', 200),
    song('nota', 200, '/wa'),
    song('sinDato', 0),
  ];
  List<String> ids(LibraryFilters f) =>
      [for (final s in applyFilters(songs, f)) s.id];

  test('sin filtros devuelve la misma lista', () {
    expect(identical(applyFilters(songs, const LibraryFilters()), songs), true);
  });

  test('oculta lo que dure igual o menos', () {
    expect(
      ids(const LibraryFilters(minSeconds: 10)).join(','),
      'larga,nota,sinDato',
    );
  });

  test('excluye la carpeta elegida', () {
    expect(
      ids(const LibraryFilters(excludedFolders: {'/wa'})).join(','),
      'corta,larga,sinDato',
    );
  });
}
