import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:audi_rep/data/local/tables/audio_tracks_table.dart';
import 'package:audi_rep/data/local/tables/player_history_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
    tables: [AudioTracks, PlayerHistory, Playlists, PlaylistSongs, BeatAnalyses])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // v1 -> v2: favoritos, conteo de reproducciones y playlists.
          // Cada paso va en try/catch porque las instalaciones hechas con
          // builds intermedios ya pueden tener parte del esquema.
          if (from < 2) {
            Future<void> safe(Future<void> Function() step) async {
              try {
                await step();
              } catch (_) {}
            }

            await safe(() => m.addColumn(audioTracks, audioTracks.isFavorite));
            await safe(() => m.addColumn(audioTracks, audioTracks.playCount));
            await safe(
                () => m.addColumn(audioTracks, audioTracks.lastPlayedAt));
            await safe(() => m.createTable(playlists));
            await safe(() => m.createTable(playlistSongs));
          }
          // v2 -> v3: golpes de ritmo analizados (se guardan para no repetir
          // el análisis de cada canción).
          if (from < 3) {
            try {
              await m.createTable(beatAnalyses);
            } catch (_) {}
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'audi_rep.db'));
    return NativeDatabase.createInBackground(
      file,
      setup: (db) {
        db.execute('PRAGMA journal_mode=WAL;');
        db.execute('PRAGMA synchronous=NORMAL;');
      },
    );
  });
}
