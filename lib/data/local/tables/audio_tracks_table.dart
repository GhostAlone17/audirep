import 'package:drift/drift.dart';

class AudioTracks extends Table {
  TextColumn get audioId => text()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get album => text().nullable()();
  TextColumn get albumArt => text().nullable()();
  TextColumn get data => text()();
  IntColumn get durationMs => integer()();
  DateTimeColumn get dateAdded => dateTime()();
  IntColumn get size => integer().nullable()();
  DateTimeColumn get dateModified => dateTime().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  IntColumn get lastPlayedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {audioId};
}

/// Golpes ya analizados de una canción.
///
/// Analizar cuesta decodificar el archivo entero (decenas de segundos), así
/// que el resultado se guarda una vez y no se repite nunca más.
class BeatAnalyses extends Table {
  TextColumn get audioId => text()();

  /// Trios `[ms, carril, fuerza]`, en enteros de 32 bits comprimidos con
  /// gzip: unos pocos KB por canción.
  BlobColumn get notes => blob()();

  /// Versión del detector que los produjo; si sube, se reanaliza.
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {audioId};
}

class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class PlaylistSongs extends Table {
  IntColumn get playlistId => integer()();
  TextColumn get audioId => text()();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {playlistId, audioId};
}
