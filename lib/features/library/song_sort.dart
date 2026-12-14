import 'package:audi_rep/core/search/song_search.dart';
import 'package:audi_rep/domain/entities/song.dart';

/// Ordenamiento disponible.
enum SortOrder {
  titleAsc,
  titleDesc,
  artistAsc,
  artistDesc,
  dateNewest,
  dateOldest,
  durationShort,
  durationLong,
}

/// Cada criterio con su versión ascendente y descendente.
const List<(String, SortOrder, SortOrder)> sortCriteria = [
  ('Título', SortOrder.titleAsc, SortOrder.titleDesc),
  ('Artista', SortOrder.artistAsc, SortOrder.artistDesc),
  ('Fecha del archivo', SortOrder.dateOldest, SortOrder.dateNewest),
  ('Duración', SortOrder.durationShort, SortOrder.durationLong),
];

/// Orden por defecto al elegir un criterio (sin invertir nada): la fecha
/// empieza por lo más nuevo; lo demás, en ascendente. La dirección se cambia
/// después con [flipOrder], en vez de depender de tocar dos veces.
SortOrder defaultOrder((String, SortOrder, SortOrder) tapped) {
  return tapped.$2 == SortOrder.dateOldest ? tapped.$3 : tapped.$2;
}

/// Invierte la dirección del criterio actual (ascendente <-> descendente)
/// manteniendo el mismo campo de orden.
SortOrder flipOrder(SortOrder current) {
  for (final c in sortCriteria) {
    if (c.$2 == current) return c.$3;
    if (c.$3 == current) return c.$2;
  }
  return current;
}

List<Song> sortSongs(List<Song> songs, SortOrder order) {
  int compare(Song a, Song b) => switch (order) {
        SortOrder.titleAsc => a.titleLower.compareTo(b.titleLower),
        SortOrder.titleDesc => b.titleLower.compareTo(a.titleLower),
        SortOrder.artistAsc => a.artistLower.compareTo(b.artistLower),
        SortOrder.artistDesc => b.artistLower.compareTo(a.artistLower),
        SortOrder.dateNewest => b.fileDate.compareTo(a.fileDate),
        SortOrder.dateOldest => a.fileDate.compareTo(b.fileDate),
        SortOrder.durationShort => a.durationMs.compareTo(b.durationMs),
        SortOrder.durationLong => b.durationMs.compareTo(a.durationMs),
      };
  return List<Song>.of(songs)..sort(compare);
}

/// Filtra por texto (misma búsqueda flexible) y ordena.
List<Song> filterAndSort(List<Song> songs, String query, SortOrder order) {
  final found = query.trim().isEmpty ? songs : searchByRelevance(songs, query);
  return sortSongs(found, order);
}
