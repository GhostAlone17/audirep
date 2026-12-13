import 'package:audi_rep/domain/entities/song.dart';

/// Interfaz del repositorio de canciones.
///
/// El dominio y la UI nunca dependen de `on_audio_query` directamente.
/// Así se puede cambiar el escáner (MediaStore, canal propio, etc.) sin tocar
/// el resto de la aplicación.
abstract class SongRepository {
  /// Escanea la biblioteca una primera vez (o completamente).
  Future<List<Song>> scanFullLibrary();

  /// Escanea solo los cambios desde la última sincronización (incremental).
  Future<List<Song>> scanIncremental();

  /// Obtiene todas las canciones guardadas en la base de datos local.
  Future<List<Song>> getAllSongs();

  /// Busca canciones por título, artista o álbum.
  Future<List<Song>> searchSongs(String query);

  /// Busca con filtros avanzados.
  Future<List<Song>> searchSongsFiltered({
    String? query,
    String? field,
    bool? favoriteOnly,
    int? minDurationMs,
    int? maxDurationMs,
  });

  /// Obtiene canciones de un álbum.
  Future<List<Song>> getSongsByAlbum(String album);

  /// Obtiene canciones de un artista.
  Future<List<Song>> getSongsByArtist(String artist);

  /// Obtiene canciones favoritas.
  Future<List<Song>> getFavoriteSongs();

  /// Alterna el estado de favorito de una canción.
  Future<void> toggleFavorite(String audioId);

  /// Incrementa el contador de reproducción.
  Future<void> incrementPlayCount(String audioId);

  /// Obtiene las más reproducidas.
  Future<List<Song>> getMostPlayed({int limit = 20});

  /// Obtiene las agregadas recientemente.
  Future<List<Song>> getRecentlyAdded({int limit = 20});

  // ─── Playlists ───

  Future<List<PlaylistInfo>> getAllPlaylists();

  Future<int> createPlaylist(String name, {String? description});

  Future<void> updatePlaylist(int id, {String? name, String? description});

  Future<void> deletePlaylist(int id);

  Future<void> addSongToPlaylist(int playlistId, String audioId);

  Future<void> removeSongFromPlaylist(int playlistId, String audioId);

  Future<List<Song>> getSongsInPlaylist(int playlistId);

  Future<int> getPlaylistSongCount(int playlistId);
}

/// Información básica de una playlist.
class PlaylistInfo {
  final int id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int songCount;

  const PlaylistInfo({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    required this.updatedAt,
    this.songCount = 0,
  });
}
