import 'package:audi_rep/data/scanner/implementation/on_audio_query_repository.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AudioScannerService {
  final OnAudioQuerySongRepository _repository;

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
