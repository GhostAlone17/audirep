import 'package:audi_rep/data/local/app_database.dart';
import 'package:audi_rep/data/local/beat_analysis_store.dart';
import 'package:audi_rep/data/local/dao/song_dao.dart';
import 'package:audi_rep/data/scanner/implementation/on_audio_query_repository.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:audi_rep/domain/entities/beat_analysis.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

/// Golpes analizados guardados: los comparten el visualizador (al abrir) y el
/// reproductor (al precalentar el análisis de la canción que empieza a sonar).
final beatStoreProvider = Provider<BeatStore>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftBeatStore(db);
});

final songDaoProvider = Provider<SongDao>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SongDao(db);
});

final songRepositoryProvider = Provider<SongRepository>((ref) {
  final dao = ref.watch(songDaoProvider);
  final db = ref.watch(appDatabaseProvider);
  return OnAudioQuerySongRepository(dao, db);
});

class AudioScannerService {
  final SongRepository _repository;

  AudioScannerService(this._repository);

  Future<List<Song>> scanFullLibrary() async {
    return _repository.scanFullLibrary();
  }

  Future<List<Song>> scanIncremental() async {
    return _repository.scanIncremental();
  }
}

final audioScannerServiceProvider = Provider((ref) {
  final repo = ref.watch(songRepositoryProvider);
  return AudioScannerService(repo);
});
