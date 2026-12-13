import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class AlbumArtService {
  static final Map<String, String> _cachePath = {};

  Future<String?> getArtworkPath({
    required int audioId,
    String? albumId,
  }) async {
    final key = '$audioId-${albumId ?? 'unknown'}';
    if (_cachePath.containsKey(key)) {
      return _cachePath[key];
    }

    // Intentar obtener desde la URI guardada en Drift
    // Por ahora retornamos null si no hay cache
    return null;
  }

  Future<void> clearCache() async {
    _cachePath.clear();
    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(appDir.path, 'artwork_cache'));
    if (cacheDir.existsSync()) {
      cacheDir.deleteSync(recursive: true);
    }
  }
}

final albumArtServiceProvider = Provider((ref) => AlbumArtService());
