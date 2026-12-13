import 'package:audi_rep/data/local/app_database.dart';
import 'package:audi_rep/data/local/dao/song_dao.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';

class OnAudioQuerySongRepository implements SongRepository {
  final SongDao _dao;

  OnAudioQuerySongRepository(this._dao, AppDatabase db);

  @override
  Future<List<Song>> scanFullLibrary() async {
    return _dao.getAllSongs().then((dt) => dt.map(_toDomain).toList());
  }

  @override
  Future<List<Song>> scanIncremental() async {
    return _dao.getAllSongs().then((dt) => dt.map(_toDomain).toList());
  }

  @override
  Future<List<Song>> getAllSongs() async {
    final dt = await _dao.getAllSongs();
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> searchSongs(String query) async {
    if (query.trim().isEmpty) return await getAllSongs();
    final dt = await _dao.searchSongs(query);
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> searchSongsFiltered({
    String? query,
    String? field,
    bool? favoriteOnly,
    int? minDurationMs,
    int? maxDurationMs,
  }) async {
    final dt = await _dao.searchSongsFiltered(
      query: query,
      field: field,
      favoriteOnly: favoriteOnly,
      minDurationMs: minDurationMs,
      maxDurationMs: maxDurationMs,
    );
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> getSongsByAlbum(String album) async {
    final dt = await _dao.getSongsByAlbum(album);
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> getSongsByArtist(String artist) async {
    final dt = await _dao.getSongsByArtist(artist);
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> getFavoriteSongs() async {
    final dt = await _dao.getFavoriteSongs();
    return dt.map(_toDomain).toList();
  }

  @override
  Future<void> toggleFavorite(String audioId) => _dao.toggleFavorite(audioId);

  @override
  Future<void> incrementPlayCount(String audioId) =>
      _dao.incrementPlayCount(audioId);

  @override
  Future<List<Song>> getMostPlayed({int limit = 20}) async {
    final dt = await _dao.getMostPlayed(limit: limit);
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> getRecentlyAdded({int limit = 20}) async {
    final dt = await _dao.getRecentlyAdded(limit: limit);
    return dt.map(_toDomain).toList();
  }

  // ─── Playlists ───

  @override
  Future<List<PlaylistInfo>> getAllPlaylists() async {
    final playlists = await _dao.getAllPlaylists();
    final result = <PlaylistInfo>[];
    for (final p in playlists) {
      final count = await _dao.getPlaylistSongCount(p.id);
      result.add(PlaylistInfo(
        id: p.id,
        name: p.name,
        description: p.description,
        createdAt: p.createdAt,
        updatedAt: p.updatedAt,
        songCount: count,
      ));
    }
    return result;
  }

  @override
  Future<int> createPlaylist(String name, {String? description}) =>
      _dao.createPlaylist(name, description: description);

  @override
  Future<void> updatePlaylist(int id, {String? name, String? description}) =>
      _dao.updatePlaylist(id, name: name, description: description);

  @override
  Future<void> deletePlaylist(int id) => _dao.deletePlaylist(id);

  @override
  Future<void> addSongToPlaylist(int playlistId, String audioId) =>
      _dao.addSongToPlaylist(playlistId, audioId);

  @override
  Future<void> removeSongFromPlaylist(int playlistId, String audioId) =>
      _dao.removeSongFromPlaylist(playlistId, audioId);

  @override
  Future<List<Song>> getSongsInPlaylist(int playlistId) async {
    final dt = await _dao.getSongsInPlaylist(playlistId);
    return dt.map(_toDomain).toList();
  }

  @override
  Future<int> getPlaylistSongCount(int playlistId) =>
      _dao.getPlaylistSongCount(playlistId);

  Song _toDomain(AudioTrack t) {
    return Song(
      id: t.audioId,
      title: t.title,
      artist: t.artist,
      album: t.album,
      albumArt: t.albumArt,
      data: t.data,
      durationMs: t.durationMs,
      dateAdded: t.dateAdded,
      trackNumber: t.playCount,
    );
  }
}
