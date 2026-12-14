import 'package:audi_rep/core/widgets/marquee_text.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter_test/flutter_test.dart';

Song _song(String title, int ms) => Song(
      id: title,
      title: title,
      artist: 'Artista',
      data: '/music/$title.mp3',
      durationMs: ms,
      dateAdded: DateTime(2026),
    );

void main() {
  final songs = [_song('Beta', 100), _song('Alfa', 300), _song('Gama', 200)];
  List<String> titles(List<Song> l) => [for (final s in l) s.title];

  test('Elegir un criterio usa su orden por defecto', () {
    expect(defaultOrder(sortCriteria.first), SortOrder.titleAsc);
    expect(defaultOrder(sortCriteria[1]), SortOrder.artistAsc);
    expect(defaultOrder(sortCriteria[3]), SortOrder.durationShort);
  });

  test('La fecha empieza por lo más nuevo', () {
    expect(defaultOrder(sortCriteria[2]), SortOrder.dateNewest);
  });

  test('La dirección se invierte por separado', () {
    expect(flipOrder(SortOrder.titleAsc), SortOrder.titleDesc);
    expect(flipOrder(SortOrder.titleDesc), SortOrder.titleAsc);
    expect(flipOrder(SortOrder.dateNewest), SortOrder.dateOldest);
    expect(flipOrder(SortOrder.dateOldest), SortOrder.dateNewest);
    expect(flipOrder(SortOrder.durationShort), SortOrder.durationLong);
  });

  test('Ordena sin modificar la lista original', () {
    expect(
      titles(sortSongs(songs, SortOrder.titleAsc)),
      ['Alfa', 'Beta', 'Gama'],
    );
    expect(songs.first.title, 'Beta');
  });

  test('Filtra por texto y ordena', () {
    expect(
      titles(filterAndSort(songs, '', SortOrder.durationLong)),
      ['Alfa', 'Gama', 'Beta'],
    );
    expect(titles(filterAndSort(songs, 'gam', SortOrder.titleAsc)), ['Gama']);
  });

  test('El texto deslizante empieza, llega al final y vuelve', () {
    expect(MarqueeText.progressAt(0), 0);
    expect(MarqueeText.progressAt(0.6), 1);
    expect(MarqueeText.progressAt(1) < 0.001, isTrue);
  });
}
