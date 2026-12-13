import 'package:audi_rep/data/local/app_database.dart';
import 'package:audi_rep/data/local/dao/song_dao.dart';
import 'package:audi_rep/data/local/tables/audio_tracks_table.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';

class OnAudioQuerySongRepository implements SongRepository {
  final SongDao _dao;
  final AppDatabase _db;

  OnAudioQuerySongRepository(this._dao, this._db);

  @override
  Future<List<Song>> scanFullLibrary() async {
    // En producción, usar on_audio_query aquí
    // Por ahora devolvemos lista vacía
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
  Future<List<Song>> getSongsByAlbum(String album) async {
    final dt = await _dao.getSongsByAlbum(album);
    return dt.map(_toDomain).toList();
  }

  @override
  Future<List<Song>> getSongsByArtist(String artist) async {
    final dt = await _dao.getSongsByArtist(artist);
    return dt.map(_toDomain).toList();
  }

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
    );
  }
}
