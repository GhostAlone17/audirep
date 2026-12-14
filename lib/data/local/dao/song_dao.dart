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

  /// Inserta o actualiza SOLO los metadatos del archivo. A diferencia de
  /// `InsertMode.replace`, conserva `isFavorite`, `playCount` y `lastPlayedAt`.
  Future<void> upsertTracks(List<AudioTracksCompanion> tracks) async {
    if (tracks.isEmpty) return;
    await batch((b) {
      for (final t in tracks) {
        b.insert(
          audioTracks,
          t,
          onConflict: DoUpdate(
            (_) => AudioTracksCompanion(
              title: t.title,
              artist: t.artist,
              album: t.album,
              data: t.data,
              durationMs: t.durationMs,
              dateAdded: t.dateAdded,
              size: t.size,
              dateModified: t.dateModified,
            ),
          ),
        );
      }
    });
  }

  /// audioId -> dateModified (ms desde epoch) de todo lo guardado.
  /// Lee solo dos columnas: es barato incluso con decenas de miles de filas.
  /// Canciones guardadas sin duración (Android aún no la había leído).
  Future<Set<String>> getIdsWithoutDuration() async {
    final rows = await (select(audioTracks)
          ..where((t) => t.durationMs.isSmallerOrEqualValue(0)))
        .get();
    return rows.map((r) => r.audioId).toSet();
  }

  Future<Map<String, int?>> getTrackStamps() async {
    final query = selectOnly(audioTracks)
      ..addColumns([audioTracks.audioId, audioTracks.dateModified]);
    final rows = await query.get();
    return {
      for (final r in rows)
        r.read(audioTracks.audioId)!:
            r.read(audioTracks.dateModified)?.millisecondsSinceEpoch,
    };
  }

  /// Elimina canciones por id, en bloques (límite de variables de SQLite).
  Future<void> deleteByIds(List<String> ids) async {
    const chunk = 500;
    for (var i = 0; i < ids.length; i += chunk) {
      final end = (i + chunk < ids.length) ? i + chunk : ids.length;
      final part = ids.sublist(i, end);
      await (delete(audioTracks)..where((t) => t.audioId.isIn(part))).go();
    }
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

  /// Returns playlists with their song count in a single query (avoids N+1).
  Future<List<({Playlist playlist, int songCount})>>
      getAllPlaylistsWithCount() async {
    // Single query: playlists LEFT JOIN playlist_songs GROUP BY playlist.id
    final query = customSelect(
      '''
      SELECT p.*, COUNT(ps.audio_id) as song_count
      FROM playlists p
      LEFT JOIN playlist_songs ps ON p.id = ps.playlist_id
      GROUP BY p.id
      ORDER BY p.updated_at DESC
      ''',
      readsFrom: {playlists, playlistSongs},
    );

    final rows = await query.get();
    return rows.map((row) {
      final playlist = Playlist(
        id: row.read<int>('id'),
        name: row.read<String>('name'),
        description: row.readNullable<String>('description'),
        createdAt: row.read<DateTime>('created_at'),
        updatedAt: row.read<DateTime>('updated_at'),
      );
      final count = row.read<int>('song_count');
      return (playlist: playlist, songCount: count);
    }).toList();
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

    // `isIn` devuelve las filas en el orden de la tabla, no en el de la
    // playlist: se reordenan según `position`. Se consulta por bloques por
    // el límite de variables de SQLite.
    final byId = <String, AudioTrack>{};
    const chunk = 500;
    for (var i = 0; i < audioIds.length; i += chunk) {
      final end = (i + chunk < audioIds.length) ? i + chunk : audioIds.length;
      final part = audioIds.sublist(i, end);
      final rows =
          await (select(audioTracks)..where((t) => t.audioId.isIn(part))).get();
      for (final row in rows) {
        byId[row.audioId] = row;
      }
    }
    return [
      for (final id in audioIds)
        if (byId[id] != null) byId[id]!,
    ];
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
