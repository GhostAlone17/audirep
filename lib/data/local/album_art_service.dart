import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query/on_audio_query.dart'
    show ArtworkFormat, ArtworkType, OnAudioQuery;

/// Carátulas incrustadas en los archivos, leídas del MediaStore.
///
/// Guarda en memoria las últimas usadas para que desplazar la lista no vuelva
/// a pedirlas al sistema.
class AlbumArtService {
  AlbumArtService._();

  static final AlbumArtService instance = AlbumArtService._();

  static const int _maxEntries = 150;

  final OnAudioQuery _query = OnAudioQuery();
  final Map<String, Future<Uint8List?>> _cache = {};

  /// [pixels] es el lado de la imagen pedida.
  Future<Uint8List?> artwork(int audioId, int pixels) {
    final key = '$audioId-$pixels';
    final cached = _cache.remove(key);
    final future = cached ?? _load(audioId, pixels);
    _cache[key] = future; // al final = usada más recientemente
    if (_cache.length > _maxEntries) _cache.remove(_cache.keys.first);
    return future;
  }

  Future<Uint8List?> _load(int audioId, int pixels) async {
    try {
      final bytes = await _query.queryArtwork(
        audioId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: pixels,
        quality: 95,
      );
      return (bytes == null || bytes.isEmpty) ? null : bytes;
    } catch (_) {
      return null; // sin permiso o sin plugin: se usa el icono por defecto
    }
  }

  void clearCache() => _cache.clear();
}

final albumArtServiceProvider = Provider((ref) => AlbumArtService.instance);
