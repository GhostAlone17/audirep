import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nombres de canales que deben coincidir exactamente con el plugin Kotlin.
class _AudioChannels {
  _AudioChannels._();
  static const String method = 'audi_rep/audio';
  static const String event = 'audi_rep/visualizer';
}

/// Puente entre Dart y el código nativo Kotlin de Android.
///
/// Expone:
/// - [setAudioSessionId]: vincula ecualizador y visualizador a la sesión de `just_audio`.
/// - [initEqualizer], [setAudioEffects]: ecualizador, graves y envolvente.
/// - [startVisualizer] / [stopVisualizer]: captura de datos FFT vía `EventChannel`.
/// - [visualizerStream]: stream de 32 valores normalizados (0.0 - 1.0) para `CustomPainter`.
class AudioNativeBridge {
  static const MethodChannel _methodChannel =
      MethodChannel(_AudioChannels.method);
  static const EventChannel _eventChannel =
      EventChannel(_AudioChannels.event);

  Stream<List<double>>? _visualizerStream;
  StreamSubscription<dynamic>? _subscription;

  /// Configura el ID de sesión de audio en Kotlin (obtenido de `just_audio`).
  /// Ambos, ecualizador y visualizador, usarán esta misma sesión.
  Future<void> setAudioSessionId(int sessionId) async {
    await _methodChannel.invokeMethod(
      'setAudioSessionId',
      {'sessionId': sessionId},
    );
  }

  /// Con [onNoisy] avisa cuando se desconectan los audífonos; con null deja de
  /// vigilar. Solo se usa cuando la app no pide el foco de audio.
  Future<void> watchBecomingNoisy(void Function()? onNoisy) async {
    _methodChannel.setMethodCallHandler((call) async {
      if (call.method == 'becomingNoisy') onNoisy?.call();
    });
    await _methodChannel.invokeMethod(
      'watchBecomingNoisy',
      {'enabled': onNoisy != null},
    );
  }

  /// Análisis de la canción completa: `notes` (tríos milisegundo, carril,
  /// fuerza), `bands` (32 bytes por fotograma) y `frameUs`.
  Future<Map<String, dynamic>?> analyzeBeats(String path) {
    return _methodChannel.invokeMapMethod<String, dynamic>(
      'analyzeBeats',
      {'path': path},
    );
  }

  /// Imagen incrustada en el archivo, sin pasar por las miniaturas del
  /// sistema; como mucho de [maxSide] píxeles. null si no trae.
  Future<Uint8List?> embeddedArtwork(int audioId, int maxSide) {
    return _methodChannel.invokeMethod<Uint8List>(
      'getEmbeddedArtwork',
      {'id': audioId, 'maxSide': maxSide},
    );
  }

  /// Reduce [bytes] a como mucho [maxSide] píxeles de lado; si ya cabe se
  /// devuelve sin recomprimir. null si algo falla (se usa el original).
  Future<Uint8List?> normalizeArtwork(Uint8List bytes, int maxSide) async {
    try {
      return await _methodChannel.invokeMethod<Uint8List>(
        'normalizeArtwork',
        {'bytes': bytes, 'maxSide': maxSide},
      );
    } catch (_) {
      return null;
    }
  }

  /// Publica el archivo en `MediaStore` (`Pictures/AudiRep`) y devuelve su
  /// `content://`, la única URI de carátula que One UI (Samsung) puede leer
  /// para pintar **nítido** el fondo de la notificación (con un `file://`
  /// privado —o sin `artUri`— se queda con una copia de ~200 px). null en
  /// Android < 10 o si falla: se conserva el comportamiento sin `artUri`.
  Future<String?> publishArtwork(String path) async {
    try {
      return await _methodChannel.invokeMethod<String>(
        'publishArtwork',
        {'path': path},
      );
    } catch (_) {
      return null;
    }
  }

  /// Borra de MediaStore las carátulas publicadas cuyo nombre no está en
  /// [keep] (los nombres llevan la huella del contenido, igual que los
  /// archivos de la caché). Solo toca `Pictures/AudiRep`.
  Future<void> pruneArtwork(List<String> keep) async {
    try {
      await _methodChannel.invokeMethod('pruneArtwork', {'keep': keep});
    } catch (_) {
      // Limpiar no es crítico.
    }
  }

  /// Duración leída del propio archivo (0 si no se puede).
  Future<int> fileDurationMs(int audioId) async {
    final ms = await _methodChannel.invokeMethod<int>(
      'getFileDuration',
      {'id': audioId},
    );
    return ms ?? 0;
  }

  /// Versión de Android (API level). 0 si no se pudo obtener.
  Future<int> getSdkInt() async {
    try {
      return await _methodChannel.invokeMethod<int>('getSdkInt') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Inicializa el ecualizador nativo para la sesión activa.
  Future<void> initEqualizer() async {
    await _methodChannel.invokeMethod('initEqualizer');
  }

  /// Ajustes de sonido. El lado nativo los recuerda y los vuelve a aplicar en
  /// cada sesión de audio nueva, y reparte la curva entre las bandas que tenga
  /// el teléfono.
  ///
  /// [levels] va en milibelios; [bass] y [surround] de 0 a 1000.
  Future<void> setAudioEffects({
    required bool enabled,
    required List<int> frequencies,
    required List<int> levels,
    required int bass,
    required int surround,
  }) async {
    await _methodChannel.invokeMethod('setEffects', {
      'enabled': enabled,
      'frequencies': frequencies,
      'levels': levels,
      'bass': bass,
      'surround': surround,
    });
  }

  /// Inicia la captura de datos FFT para el visualizador.
  Future<void> startVisualizer() async {
    await _methodChannel.invokeMethod('startVisualizer');
    _startListening();
  }

  /// Detiene la captura y cierra el stream.
  Future<void> stopVisualizer() async {
    await _subscription?.cancel();
    _subscription = null;
    await _methodChannel.invokeMethod('stopVisualizer');
  }

  void _startListening() {
    if (_subscription != null) return;
    // El stream se crea UNA sola vez. La pantalla de ondas se suscribe al
    // abrirse y se queda con ese objeto: si al reanudar se creaba otro, los
    // datos iban al nuevo y las ondas quedaban congeladas.
    _visualizerStream ??= _eventChannel
        .receiveBroadcastStream()
        .map((data) => (data as List).cast<double>());
    _subscription = _visualizerStream?.listen(
      (data) {},
      onError: (e) {},
    );
  }

  /// Stream de datos del visualizador: lista de 32 valores normalizados (0.0 - 1.0).
  Stream<List<double>> get visualizerStream {
    _startListening();
    return _visualizerStream!;
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}

final audioNativeBridgeProvider = Provider((ref) => AudioNativeBridge());
