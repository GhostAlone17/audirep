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

  @override
  Set<Column> get primaryKey => {audioId};
}
