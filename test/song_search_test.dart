import 'package:audi_rep/core/search/song_search.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_test/flutter_test.dart';

Song _song(String id, String title, String artist, [String? album]) => Song(
      id: id,
      title: title,
      artist: artist,
      album: album,
      data: '/music/$id.mp3',
      durationMs: 1000,
      dateAdded: DateTime(2026),
    );

void main() {
  final songs = [
    _song('1', 'Canción del Corazón', 'José Peña'),
    _song('2', 'Bohemian Rhapsody', 'Queen', 'A Night at the Opera'),
    _song('3', 'Another One Bites the Dust', 'Queen'),
    _song('4', 'mi_pista-final (remix)', 'Desconocido'),
  ];

  List<String> ids(String query, {String? field}) =>
      searchByRelevance(songs, query, field: field).map((s) => s.id).toList();

  test('ignora acentos y mayúsculas', () {
    expect(ids('cancion corazon'), ['1']);
    expect(ids('PENA'), ['1']);
  });

  test('acepta palabras en cualquier orden y entre campos', () {
    expect(ids('rhapsody queen'), ['2']);
  });

  test('ignora guiones y paréntesis', () {
    expect(ids('pista final remix'), ['4']);
  });

  test('perdona errores de tecleo', () {
    expect(ids('bohemain'), ['2']);
    expect(ids('rapsody'), ['2']);
  });

  test('respeta el campo elegido', () {
    expect(ids('queen', field: 'title'), isEmpty);
    expect(ids('opera', field: 'album'), ['2']);
  });

  test('no devuelve resultados sin relación', () {
    expect(ids('zzzz'), isEmpty);
  });
}
