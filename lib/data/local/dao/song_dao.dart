import 'package:drift/drift.dart';
import 'package:audi_rep/data/local/app_database.dart';
import 'package:audi_rep/data/local/tables/audio_tracks_table.dart';

part 'song_dao.g.dart';

@DriftAccessor(tables: [AudioTracks, Playlists, PlaylistSongs])
class SongDao extends DatabaseAccessor<AppDatabase> with _$SongDaoMixin {
  SongDao(AppDatabase db) : super(db);

  // ─── Canciones ───

  Future<List<AudioTrack>> getAllSongs() => select(audioTracks).get();

  Future<List<AudioTrack>> getAllWithMetadata() => select(audioTracks).get();

  Future<List<AudioTrack>> searchSongs(String query) {
    return (select(audioTracks)
          ..where((t) =>
              t.title.contains(query) |
              t.artist.contains(query) |
              t.album.contains(query)))
        .get();
  }

  Future<List<AudioTrack>> searchSongsFiltered({
    String? query,
    String? field,
    bool? favoriteOnly,
    int? minDurationMs,
    int? maxDurationMs,
  }) {
    var stmt = select(audioTracks);
    if (query != null && query.isNotEmpty) {
      stmt = stmt..where((t) {
        switch (field) {
          case 'title':
            return t.title.contains(query);
          case 'artist':
            return t.artist.contains(query);
          case 'album':
            return t.album.contains(query);
          default:
            return t.title.contains(query) |
                t.artist.contains(query) |
                t.album.contains(query);
        }
      });
    }
    if (favoriteOnly == true) {
      stmt = stmt..where((t) => t.isFavorite.equals(true));
    }
    if (minDurationMs != null) {
      stmt = stmt..where((t) => t.durationMs.isBiggerOrEqualValue(minDurationMs));
    }
    if (maxDurationMs != null) {
      stmt = stmt..where((t) => t.durationMs.isSmallerOrEqualValue(maxDurationMs));
    }
    return stmt.get();
  }

  Future<List<AudioTrack>> getSongsByAlbum(String album) {
    return (select(audioTracks)..where((t) => t.album.equals(album))).get();
  }

  Future<List<AudioTrack>> getSongsByArtist(String artist) {
    return (select(audioTracks)..where((t) => t.artist.equals(artist))).get();
  }

  Future<List<AudioTrack>> getFavoriteSongs() {
    return (select(audioTracks)
          ..where((t) => t.isFavorite.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)]))
        .get();
  }

  Future<void> toggleFavorite(String audioId) async {
    final song = await (select(audioTracks)
          ..where((t) => t.audioId.equals(audioId)))
        .getSingleOrNull();
    if (song != null) {
      await (update(audioTracks)..where((t) => t.audioId.equals(audioId)))
          .write(AudioTracksCompanion(isFavorite: Value(!song.isFavorite)));
    }
  }

  Future<void> incrementPlayCount(String audioId) async {
    final song = await (select(audioTracks)
          ..where((t) => t.audioId.equals(audioId)))
        .getSingleOrNull();
    if (song != null) {
      await (update(audioTracks)..where((t) => t.audioId.equals(audioId))).write(
        AudioTracksCompanion(
          playCount: Value(song.playCount + 1),
          lastPlayedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    }
  }

  Future<List<AudioTrack>> getMostPlayed({int limit = 20}) {
    return (select(audioTracks)
          ..where((t) => t.playCount.isBiggerThanValue(0))
          ..orderBy([(t) => OrderingTerm.desc(t.playCount)])
          ..limit(limit))
        .get();
  }

  Future<List<AudioTrack>> getRecentlyAdded({int limit = 20}) {
    return (select(audioTracks)
          ..orderBy([(t) => OrderingTerm.desc(t.dateAdded)])
          ..limit(limit))
        .get();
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
          ..where((t) => t.audioId.isNotIn(currentAudioIds)))
        .go();
  }

  // ─── Playlists ───

  Future<List<Playlist>> getAllPlaylists() {
    return (select(playlists)..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<Playlist?> getPlaylistById(int id) {
    return (select(playlists)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> createPlaylist(String name, {String? description}) {
    return into(playlists).insert(PlaylistsCompanion.insert(
      name: name,
      description: Value(description),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
  }

  Future<void> updatePlaylist(int id, {String? name, String? description}) {
    return (update(playlists)..where((t) => t.id.equals(id))).write(
      PlaylistsCompanion(
        name: name != null ? Value(name) : const Value.absent(),
        description: description != null
            ? Value(description)
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deletePlaylist(int id) async {
    await (delete(playlistSongs)..where((t) => t.playlistId.equals(id))).go();
    await (delete(playlists)..where((t) => t.id.equals(id))).go();
  }

  Future<void> addSongToPlaylist(int playlistId, String audioId) async {
    // Get max position
    final maxPos = await (select(playlistSongs)
          ..where((t) => t.playlistId.equals(playlistId)))
        .get();
    final position = maxPos.isEmpty
        ? 0
        : maxPos.map((e) => e.position).reduce((a, b) => a > b ? a : b) + 1;

    await into(playlistSongs).insert(
      PlaylistSongsCompanion.insert(
        playlistId: playlistId,
        audioId: audioId,
        position: position,
      ),
      mode: InsertMode.replace,
    );

    await (update(playlists)..where((t) => t.id.equals(playlistId)))
        .write(PlaylistsCompanion(updatedAt: Value(DateTime.now())));
  }

  Future<void> removeSongFromPlaylist(int playlistId, String audioId) async {
    await (delete(playlistSongs)
          ..where((t) =>
              t.playlistId.equals(playlistId) & t.audioId.equals(audioId)))
        .go();

    // Reorder remaining songs
    final remaining = await (select(playlistSongs)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    for (var i = 0; i < remaining.length; i++) {
      await (update(playlistSongs)
            ..where((t) =>
                t.playlistId.equals(playlistId) &
                t.audioId.equals(remaining[i].audioId)))
          .write(PlaylistSongsCompanion(position: Value(i)));
    }

    await (update(playlists)..where((t) => t.id.equals(playlistId)))
        .write(PlaylistsCompanion(updatedAt: Value(DateTime.now())));
  }

  Future<List<AudioTrack>> getSongsInPlaylist(int playlistId) async {
    final playlistSongRows = await (select(playlistSongs)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();

    if (playlistSongRows.isEmpty) return [];

    final audioIds = playlistSongRows.map((e) => e.audioId).toList();
    return (select(audioTracks)..where((t) => t.audioId.isIn(audioIds))).get();
  }

  Future<int> getPlaylistSongCount(int playlistId) async {
    final result = await (select(playlistSongs)
          ..where((t) => t.playlistId.equals(playlistId)))
        .get();
    return result.length;
  }

  // ─── Estadísticas ───

  Future<int> getTotalSongs() async {
    final result = await customSelect('SELECT COUNT(*) as c FROM audio_tracks')
        .getSingle();
    return result.data['c'] as int;
  }

  Future<int> getFavoriteCount() async {
    final result = await customSelect(
            'SELECT COUNT(*) as c FROM audio_tracks WHERE is_favorite = 1')
        .getSingle();
    return result.data['c'] as int;
  }

  Future<int> getPlaylistCount() async {
    final result =
        await customSelect('SELECT COUNT(*) as c FROM playlists').getSingle();
    return result.data['c'] as int;
  }
}
