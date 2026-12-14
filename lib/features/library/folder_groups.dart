import 'package:audi_rep/domain/entities/song.dart';

/// Canciones que comparten carpeta en el almacenamiento.
class FolderGroup {
  /// Ruta completa de la carpeta (p. ej. /storage/emulated/0/Music/Rock).
  final String path;

  /// Último tramo de la ruta (p. ej. "Rock").
  final String name;
  final List<Song> songs;

  const FolderGroup({
    required this.path,
    required this.name,
    required this.songs,
  });

  /// Ruta legible: oculta el prefijo del almacenamiento interno.
  String get displayPath {
    const internal = '/storage/emulated/0';
    if (path == internal) return 'Almacenamiento interno';
    if (path.startsWith('$internal/')) {
      return 'Almacenamiento interno/${path.substring(internal.length + 1)}';
    }
    return path;
  }
}

/// Carpeta que contiene el archivo, o '/' si la ruta no tiene directorio.
String parentFolder(String filePath) {
  final slash = filePath.lastIndexOf('/');
  if (slash <= 0) return '/';
  return filePath.substring(0, slash);
}

/// Agrupa por carpeta. Las carpetas salen ordenadas por nombre y las
/// canciones de cada una por título.
List<FolderGroup> groupSongsByFolder(List<Song> songs) {
  final map = <String, List<Song>>{};
  for (final song in songs) {
    map.putIfAbsent(parentFolder(song.data), () => []).add(song);
  }
  final groups = <FolderGroup>[
    for (final entry in map.entries)
      FolderGroup(
        path: entry.key,
        name: _lastSegment(entry.key),
        songs: entry.value
          ..sort((a, b) => a.titleLower.compareTo(b.titleLower)),
      ),
  ]..sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.path.compareTo(b.path);
    });
  return groups;
}

String _lastSegment(String path) {
  if (path == '/') return '/';
  final slash = path.lastIndexOf('/');
  return slash < 0 ? path : path.substring(slash + 1);
}
