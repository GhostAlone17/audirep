import 'package:drift/drift.dart';
import 'package:audi_rep/data/local/app_database.dart';
import 'package:audi_rep/data/local/tables/audio_tracks_table.dart';

part 'song_dao.g.dart';

@DriftAccessor(tables: [AudioTracks])
class SongDao extends DatabaseAccessor<AppDatabase> with _$SongDaoMixin {
  SongDao(AppDatabase db) : super(db);

  Future<List<AudioTrack>> getAllSongs() => select(audioTracks).get();

  Future<List<AudioTrack>> getAllWithMetadata() => select(audioTracks).get();

  Future<List<AudioTrack>> searchSongs(String query) {
    return (select(audioTracks)
          ..where((t) => t.title.contains(query) | t.artist.contains(query)))
        .get();
  }

  Future<List<AudioTrack>> getSongsByAlbum(String album) {
    return (select(audioTracks)..where((t) => t.album.equals(album))).get();
  }

  Future<List<AudioTrack>> getSongsByArtist(String artist) {
    return (select(audioTracks)..where((t) => t.artist.equals(artist))).get();
  }

  Future<void> insertTracks(List<AudioTracksCompanion> tracks) async {
    await batch((batch) {
      for (final track in tracks) {
        batch.insert(audioTracks, track, mode: InsertMode.replace);
      }
    });
  }

  Future<bool> exists(String audioId) async {
    final result = await (select(audioTracks)
          ..where((t) => t.audioId.equals(audioId)))
        .get();
    return result.isNotEmpty;
  }

  Future<void> deleteMissing(List<String> currentAudioIds) async {
    if (currentAudioIds.isEmpty) return;
    await (delete(audioTracks)
          ..where((t) => t.audioId.isNotIn(currentAudioIds))).go();
  }
}
