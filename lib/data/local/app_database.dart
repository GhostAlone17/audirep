import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:audi_rep/data/local/tables/audio_tracks_table.dart';
import 'package:audi_rep/data/local/tables/player_history_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [AudioTracks, PlayerHistory])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'audi_rep.db'));
    // Use NativeDatabase directly (not createInBackground) to avoid
    // "database is locked" errors from concurrent isolate access.
    return NativeDatabase(file);
  });
}
