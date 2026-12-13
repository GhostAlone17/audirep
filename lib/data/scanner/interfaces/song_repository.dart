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

  /// Obtiene canciones de un álbum.
  Future<List<Song>> getSongsByAlbum(String album);

  /// Obtiene canciones de un artista.
  Future<List<Song>> getSongsByArtist(String artist);
}
