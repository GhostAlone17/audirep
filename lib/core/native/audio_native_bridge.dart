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
/// - [initEqualizer], [setEqualizerBand], [setBassBoost*], [setVirtualizerEnabled]: ecualizador.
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

  /// Número de bandas disponibles del ecualizador.
  Future<int> getEqualizerBandCount() async {
    final result = await _methodChannel.invokeMethod<int>(
      'getEqualizerBandCount',
    );
    return result ?? 0;
  }

  /// Rango [mínimo, máximo] de niveles para cada banda (milibelios).
  Future<List<int>> getEqualizerBandRange() async {
    final result = await _methodChannel.invokeMethod<List<int>>(
      'getEqualizerBandRange',
    );
    return result ?? [0, 1000];
  }

  /// Establece el nivel de una banda del ecualizador.
  Future<void> setEqualizerBand(int band, int level) async {
    await _methodChannel.invokeMethod(
      'setEqualizerBand',
      {'band': band, 'level': level},
    );
  }

  /// Habilita/deshabilita BassBoost.
  Future<void> setBassBoostEnabled(bool enabled) async {
    await _methodChannel.invokeMethod(
      'setBassBoostEnabled',
      {'enabled': enabled},
    );
  }

  /// Fuerza de BassBoost (0 - 1000).
  Future<void> setBassBoostStrength(int strength) async {
    await _methodChannel.invokeMethod(
      'setBassBoostStrength',
      {'strength': strength},
    );
  }

  /// Habilita/deshabilita Virtualizer (audio espacial).
  Future<void> setVirtualizerEnabled(bool enabled) async {
    await _methodChannel.invokeMethod(
      'setVirtualizerEnabled',
      {'enabled': enabled},
    );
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
    _visualizerStream = _eventChannel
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
