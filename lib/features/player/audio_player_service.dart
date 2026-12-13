import 'dart:async';
import 'dart:io';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// Estado de reproducción expuesto a la UI y al visualizador.
class AudioPlayerState {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Song? currentSong;

  /// Hay una canción siguiente en la cola actual.
  final bool hasNext;

  /// Último error de reproducción (archivo faltante, formato no soportado...).
  final String? errorMessage;

  const AudioPlayerState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentSong,
    this.hasNext = false,
    this.errorMessage,
  });

  AudioPlayerState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    Song? currentSong,
    bool? hasNext,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentSong: currentSong ?? this.currentSong,
      hasNext: hasNext ?? this.hasNext,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Servicio que envuelve `just_audio` y el puente nativo de Android.
///
/// La UI y el visualizador solo dependen de este controlador, nunca de
/// `just_audio` ni de `MethodChannel` directamente.
///
/// El `AudioPlayer` se crea de forma diferida (al reproducir la primera
/// canción): así abrir la app no inicializa el motor de audio y los widgets
/// que solo leen el estado (mini-reproductor) no tocan plugins nativos.
class AudioPlayerService extends StateNotifier<AudioPlayerState> {
  AudioPlayer? _playerInstance;
  final AudioNativeBridge _native = AudioNativeBridge();
  final List<StreamSubscription<dynamic>> _subs = [];

  List<Song> _queue = const [];
  int _queueIndex = -1;

  /// La posición se emite cada 250 ms como máximo (suficiente para una barra
  /// de progreso y evita reconstruir la UI en cada frame).
  static const Duration _positionPeriod = Duration(milliseconds: 250);

  /// Si ya pasaron más de estos segundos, "anterior" reinicia la canción.
  static const Duration _restartThreshold = Duration(seconds: 3);

  AudioPlayerService() : super(const AudioPlayerState());

  AudioPlayer get _player => _playerInstance ??= _createPlayer();

  AudioPlayer _createPlayer() {
    final p = AudioPlayer();
    _subs.add(p
        .createPositionStream(
          minPeriod: _positionPeriod,
          maxPeriod: _positionPeriod,
        )
        .listen((pos) {
      if (mounted && pos != state.position) {
        state = state.copyWith(position: pos);
      }
    }));
    _subs.add(p.durationStream.listen((dur) {
      if (mounted) state = state.copyWith(duration: dur ?? Duration.zero);
    }));
    _subs.add(p.playerStateStream.listen((ps) {
      if (!mounted) return;
      if (ps.playing != state.isPlaying) {
        state = state.copyWith(isPlaying: ps.playing);
      }
      if (ps.processingState == ProcessingState.completed) _onCompleted();
    }));
    // Ecualizador y visualizador se enlazan a la sesión de audio en cuanto
    // just_audio la publica (no hay que esperar a que termine la canción).
    _subs.add(p.androidAudioSessionIdStream.listen((id) {
      if (id != null) _attachNative(id);
    }));
    return p;
  }

  Future<void> _attachNative(int sessionId) async {
    try {
      await _native.setAudioSessionId(sessionId);
      await _native.initEqualizer();
    } catch (e) {
      debugPrint('Audio nativo no disponible: $e');
    }
  }

  void _syncQueueFlags() {
    state = state.copyWith(
      hasNext: _queueIndex >= 0 && _queueIndex + 1 < _queue.length,
    );
  }

  /// Fin de canción: avanza en la cola, o se detiene al final de la misma.
  void _onCompleted() {
    if (_queueIndex + 1 < _queue.length) {
      unawaited(next());
    } else {
      unawaited(() async {
        await _player.pause();
        await _player.seek(Duration.zero);
      }());
    }
  }

  /// Reproduce una sola canción (la cola pasa a ser solo esa canción).
  Future<void> play(Song song) async {
    _queue = [song];
    _queueIndex = 0;
    await _load(song);
  }

  /// Reproduce una lista de canciones desde un índice; "siguiente" y
  /// "anterior" se mueven dentro de esa lista.
  Future<void> playSongFromQueue(List<Song> songs, int index) async {
    if (index < 0 || index >= songs.length) return;
    _queue = songs;
    _queueIndex = index;
    await _load(songs[index]);
  }

  /// Carga y reproduce una canción desde un archivo local.
  Future<void> _load(Song song) async {
    state = state.copyWith(clearError: true);
    try {
      if (!await File(song.data).exists()) {
        throw const FileSystemException('El archivo ya no existe');
      }
      await _player.setFilePath(song.data);
    } catch (e) {
      debugPrint('No se pudo cargar "${song.title}": $e');
      state = state.copyWith(
        errorMessage: 'No se pudo reproducir "${song.title}"',
      );
      return;
    }

    state = state.copyWith(
      currentSong: song,
      isPlaying: true,
      position: Duration.zero,
    );
    _syncQueueFlags();
    // OJO: el Future de play() solo se completa cuando la reproducción
    // termina o se pausa. No se espera, o el resto del método tardaría
    // toda la duración de la canción.
    unawaited(_player.play());
  }

  /// Canción anterior: si ya avanzó más de 3 s (o es la primera), reinicia.
  Future<void> previous() async {
    if (_queueIndex <= 0 || state.position > _restartThreshold) {
      if (state.currentSong != null) await seek(Duration.zero);
      return;
    }
    _queueIndex--;
    await _load(_queue[_queueIndex]);
  }

  /// Canción siguiente en la cola (no hace nada en la última).
  Future<void> next() async {
    if (_queueIndex < 0 || _queueIndex + 1 >= _queue.length) return;
    _queueIndex++;
    await _load(_queue[_queueIndex]);
  }

  /// Pausa / reanuda.
  Future<void> toggle() async {
    if (state.currentSong == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      unawaited(_player.play());
    }
    state = state.copyWith(isPlaying: _player.playing);
  }

  /// Busca a una posición.
  Future<void> seek(Duration position) async {
    await _player.seek(position);
    // Actualiza al instante para que la barra responda sin esperar el tick.
    state = state.copyWith(position: position);
  }

  /// Detiene todo y cierra el visualizador.
  Future<void> stop() async {
    await _playerInstance?.stop();
    await stopVisualizer();
    _queue = const [];
    _queueIndex = -1;
    state = const AudioPlayerState();
  }

  /// Inicia el visualizador (llamar desde la pantalla de ondas).
  Future<void> startVisualizer() async {
    try {
      await _native.startVisualizer();
    } catch (e) {
      debugPrint('Visualizador no disponible: $e');
    }
  }

  /// Detiene el visualizador.
  Future<void> stopVisualizer() async {
    try {
      await _native.stopVisualizer();
    } catch (_) {}
  }

  /// Stream de datos FFT listo para pintar en `CustomPainter`.
  Stream<List<double>> get visualizerStream => _native.visualizerStream;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _native.dispose();
    _playerInstance?.dispose();
    super.dispose();
  }
}

final audioPlayerServiceProvider =
    StateNotifierProvider<AudioPlayerService, AudioPlayerState>((ref) {
  return AudioPlayerService();
});
