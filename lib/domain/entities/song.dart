import 'package:audi_rep/core/search/song_search.dart';

/// Entidad de dominio: canción de la biblioteca.
class Song {
  final String id;
  final String title;
  final String artist;
  final String? album;
  final String? albumArt; // ruta o URI de la carátula
  final String data; // ruta del archivo de audio
  final int durationMs;
  final DateTime dateAdded;
  final int trackNumber;

  /// Fecha de modificación del archivo (no la del escaneo).
  final DateTime? dateModified;

  // Precalculated lowercase fields for efficient sorting (computed once).
  late final String titleLower = title.toLowerCase();
  late final String artistLower = artist.toLowerCase();
  late final String albumLower = (album ?? '').toLowerCase();

  // Texto sin acentos ni signos para el buscador (se calcula una vez).
  late final String titleSearch = normalizeForSearch(title);
  late final String artistSearch = normalizeForSearch(artist);
  late final String albumSearch = normalizeForSearch(album ?? '');

  /// Fecha del archivo; si el sistema no la da, la de alta.
  DateTime get fileDate => dateModified ?? dateAdded;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    this.albumArt,
    required this.data,
    required this.durationMs,
    required this.dateAdded,
    this.trackNumber = 0,
    this.dateModified,
  });

  /// Crea una copia con campos modificados.
  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? albumArt,
    String? data,
    int? durationMs,
    DateTime? dateAdded,
    int? trackNumber,
    DateTime? dateModified,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArt: albumArt ?? this.albumArt,
      data: data ?? this.data,
      durationMs: durationMs ?? this.durationMs,
      dateAdded: dateAdded ?? this.dateAdded,
      trackNumber: trackNumber ?? this.trackNumber,
      dateModified: dateModified ?? this.dateModified,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Song(id: $id, title: $title, artist: $artist)';
}
