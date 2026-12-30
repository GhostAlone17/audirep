import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:flutter/foundation.dart';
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

  /// Imágenes ya cargadas, para pintarlas en el primer fotograma.
  final Map<String, Uint8List> _ready = {};

  /// Bytes ya disponibles sin esperar: el tamaño pedido o, si aún no está, el
  /// más grande que haya de la misma canción. null si no hay ninguno.
  Uint8List? peek(int audioId, int pixels) {
    final exact = _ready['$audioId-$pixels'];
    if (exact != null) return exact;
    Uint8List? best;
    var bestPixels = 0;
    for (final entry in _ready.entries) {
      final size = int.parse(entry.key.substring(entry.key.lastIndexOf('-') + 1));
      if (entry.key == '$audioId-$size' && size > bestPixels) {
        best = entry.value;
        bestPixels = size;
      }
    }
    return best;
  }

  /// Solo para pruebas: deja una imagen como ya cargada.
  @visibleForTesting
  void prime(int audioId, int pixels, Uint8List bytes) {
    final key = '$audioId-$pixels';
    _cache[key] = Future.value(bytes);
    _ready[key] = bytes;
  }

  /// [pixels] es el lado de la imagen pedida.
  Future<Uint8List?> artwork(int audioId, int pixels) {
    final key = '$audioId-$pixels';
    final cached = _cache.remove(key);
    final future = cached ?? _load(audioId, pixels);
    _cache[key] = future; // al final = usada más recientemente
    if (cached == null) {
      future.then((bytes) {
        // Solo si la entrada sigue vigente (no se expulsó ni se limpió).
        if (!identical(_cache[key], future)) return;
        if (bytes != null) {
          _ready[key] = bytes;
        } else {
          _cache.remove(key); // falló: se vuelve a intentar la próxima vez
        }
      });
    }
    if (_cache.length > _maxEntries) {
      final oldest = _cache.keys.first;
      _cache.remove(oldest);
      _ready.remove(oldest);
    }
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
      if (bytes != null && bytes.isNotEmpty) return bytes;
    } catch (_) {
      // Arrancando desde un widget on_audio_query no está disponible.
    }
    // En grande ya se intentó arriba.
    if (pixels > _thumbnailLimit) return null;
    try {
      return await _native.embeddedArtwork(audioId, pixels);
    } catch (_) {
      return null; // sin permiso o sin plugin: se usa el icono por defecto
    }
  }

  void clearCache() {
    _cache.clear();
    _ready.clear();
  }

  /// Reduce una imagen a como mucho [maxSide] píxeles de lado; si ya cabe se
  /// devuelve sin recomprimir. Lo usa la notificación: una carátula propia
  /// enorme (una foto de 3000 px) no debe llenar la memoria del sistema.
  /// null si algo falla (el llamador conserva el original).
  Future<Uint8List?> normalize(Uint8List bytes, int maxSide) {
    return _native.normalizeArtwork(bytes, maxSide);
  }
}

final albumArtServiceProvider = Provider((ref) => AlbumArtService.instance);
