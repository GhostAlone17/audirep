import 'dart:io';

import 'package:audi_rep/data/local/album_art_service.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Archivo con la carátula de [song] para los widgets: la elegida por el
/// usuario o, si no, la incrustada (en pequeño, en la carpeta temporal de la
/// app, fuera de la galería).
Future<String?> widgetArtPath(Song song, String? customCover) async {
  if (customCover != null && await File(customCover).exists()) {
    return customCover;
  }
  final id = int.tryParse(song.id);
  if (id == null) return null;
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, 'widget_art_$id.jpg'));
  if (await file.exists()) {
    await file.setLastModified(DateTime.now()); // en uso: que no se borre
    return file.path;
  }
  final bytes = await AlbumArtService.instance.artwork(id, 300);
  if (bytes == null) return null;
  await file.writeAsBytes(bytes, flush: true);
  await _prune(dir);
  return file.path;
}

/// Deja solo las imágenes recientes: el widget muestra cuatro a la vez.
Future<void> _prune(Directory dir) async {
  final files = <File>[
    await for (final e in dir.list())
      if (e is File && p.basename(e.path).startsWith('widget_art_')) e,
  ];
  files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  for (final old in files.skip(200)) {
    await old.delete();
  }
}
