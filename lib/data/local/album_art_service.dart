import 'dart:typed_data';

import 'package:audi_rep/core/native/audio_native_bridge.dart';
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

  static const int _thumbnailLimit = 200;

  final OnAudioQuery _query = OnAudioQuery();
  final AudioNativeBridge _native = AudioNativeBridge();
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
    // En grande se usa la imagen original: la miniatura de Android suele ser
    // más pequeña que la pantalla y se ve pixelada.
    if (pixels > _thumbnailLimit) {
      try {
        final original = await _native.embeddedArtwork(audioId, pixels);
        if (original != null && original.isNotEmpty) return original;
      } catch (_) {
        // Sin plugin nativo: se intenta con la miniatura.
      }
    }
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

  /// Reduce una imagen a como mucho [maxSide] píxeles de lado; si ya cabe se
  /// devuelve sin recomprimir. Lo usa la notificación: una carátula propia
  /// enorme (una foto de 3000 px) no debe llenar la memoria del sistema.
  /// null si algo falla (el llamador conserva el original).
  Future<Uint8List?> normalize(Uint8List bytes, int maxSide) {
    return _native.normalizeArtwork(bytes, maxSide);
  }
}

final albumArtServiceProvider = Provider((ref) => AlbumArtService.instance);
