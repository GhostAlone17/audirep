import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/search/song_search.dart';
import 'package:audi_rep/data/local/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:on_audio_query/on_audio_query.dart' show OnAudioQuery, SongModel;
import 'package:audi_rep/data/local/dao/song_dao.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';

class OnAudioQuerySongRepository implements SongRepository {
  final SongDao _dao;

  OnAudioQuerySongRepository(this._dao, AppDatabase db);

  final OnAudioQuery _query = OnAudioQuery();
  final AudioNativeBridge _native = AudioNativeBridge();
  Future<void>? _syncing;

  /// Reescanea todo el MediaStore y actualiza todos los metadatos.
  @override
  Future<List<Song>> scanFullLibrary() async {
    await _sync(force: true);
    return getAllSongs();
  }

  /// Solo procesa archivos nuevos, modificados o eliminados.
  @override
  Future<List<Song>> scanIncremental() async {
    await _sync(force: false);
    return getAllSongs();
  }

  /// Evita escaneos simultáneos: si hay uno en curso, se espera a ese.
  Future<void> _sync({required bool force}) {
    return _syncing ??= _doSync(force).whenComplete(() => _syncing = null);
  }

  Future<void> _doSync(bool force) async {
    final deviceSongs = await _query.querySongs();
    final music = deviceSongs
        .where((s) =>
            (s.isMusic ?? true) &&
            s.data.isNotEmpty &&
            // Los tonos recortados por la app no son canciones.
            !s.data.contains('/Ringtones/AudiRep/'))
        .toList();

    // Sin permiso (o sin música) el MediaStore devuelve vacío: no borramos
    // la base de datos, para no perder favoritos ni playlists.
    if (music.isEmpty) return;

    final stamps = await _dao.getTrackStamps();
    final withoutDuration = await _dao.getIdsWithoutDuration();
    final deviceIds = <String>{};
    final changed = <AudioTracksCompanion>[];

    for (final s in music) {
      final id = s.id.toString();
      deviceIds.add(id);
      final modifiedMs = s.dateModified != null ? s.dateModified! * 1000 : null;
      // Las que quedaron sin duración se vuelven a intentar siempre.
      if (!force &&
          stamps.containsKey(id) &&
          stamps[id] == modifiedMs &&
          !withoutDuration.contains(id)) {
        continue;
      }
      var durationMs = s.duration ?? 0;
      // Android tarda en leer los archivos recién copiados o descargados.
      if (durationMs <= 0) durationMs = await _readDuration(s.id);
      changed.add(_toCompanion(s, id, modifiedMs, durationMs));
    }

    final removed = stamps.keys.where((id) => !deviceIds.contains(id)).toList();

    await _dao.upsertTracks(changed);
    await _dao.deleteByIds(removed);
  }

  Future<int> _readDuration(int audioId) async {
    try {
      return await _native.fileDurationMs(audioId);
    } catch (_) {
      return 0;
    }
  }

  AudioTracksCompanion _toCompanion(
      SongModel s, String id, int? modifiedMs, int durationMs) {
    String clean(String? v, String fallback) {
      final t = (v ?? '').trim();
      return (t.isEmpty || t == '<unknown>') ? fallback : t;
    }

    return AudioTracksCompanion(
      audioId: Value(id),
      title: Value(clean(s.title, clean(s.displayNameWOExt, 'Sin título'))),
      artist: Value(clean(s.artist, 'Artista desconocido')),
      album: Value(s.album),
      data: Value(s.data),
      durationMs: Value(durationMs),
      dateAdded: Value(
          DateTime.fromMillisecondsSinceEpoch((s.dateAdded ?? 0) * 1000)),
      size: Value(s.size),
      dateModified: Value(modifiedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(modifiedMs)),
    );
  }

  @override
  Future<List<Song>> getAllSongs() async {
    final dt = await _dao.getAllSongs();
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> searchSongs(String query) async {
    return searchByRelevance(await getAllSongs(), query);
  }

  @override
  Future<List<Song>> searchSongsFiltered({
    String? query,
    String? field,
    bool? favoriteOnly,
    int? minDurationMs,
    int? maxDurationMs,
  }) async {
    // La BD filtra favoritos y duración; el texto se compara en Dart para
    // ignorar acentos y errores de tecleo.
    final dt = await _dao.searchSongsFiltered(
      favoriteOnly: favoriteOnly,
      minDurationMs: minDurationMs,
      maxDurationMs: maxDurationMs,
    );
    return searchByRelevance(
      dt.map(_toDomain).toList(),
      query ?? '',
      field: field,
    );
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
    final rows = await _dao.getAllPlaylistsWithCount();
    return rows.map((r) => PlaylistInfo(
          id: r.playlist.id,
          name: r.playlist.name,
          description: r.playlist.description,
          createdAt: r.playlist.createdAt,
          updatedAt: r.playlist.updatedAt,
          songCount: r.songCount,
        ))
        .toList();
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
      dateModified: t.dateModified,
    );
  }
}
