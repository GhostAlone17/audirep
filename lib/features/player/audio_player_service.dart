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

  /// Último error de reproducción (archivo faltante, formato no soportado...).
  final String? errorMessage;

  const AudioPlayerState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentSong,
    this.errorMessage,
  });

  AudioPlayerState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    Song? currentSong,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentSong: currentSong ?? this.currentSong,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Servicio que envuelve `just_audio` y el puente nativo de Android.
///
/// La UI y el visualizador solo dependen de este controlador, nunca de
/// `just_audio` ni de `MethodChannel` directamente.
class AudioPlayerService extends StateNotifier<AudioPlayerState> {
  final AudioPlayer _player = AudioPlayer();
  final AudioNativeBridge _native = AudioNativeBridge();
  final List<StreamSubscription<dynamic>> _subs = [];

  /// La posición se emite cada 250 ms como máximo (suficiente para una barra
  /// de progreso y evita reconstruir la UI en cada frame).
  static const Duration _positionPeriod = Duration(milliseconds: 250);

  AudioPlayerService() : super(const AudioPlayerState()) {
    _subs.add(_player
        .createPositionStream(
          minPeriod: _positionPeriod,
          maxPeriod: _positionPeriod,
        )
        .listen((pos) {
      if (mounted && pos != state.position) {
        state = state.copyWith(position: pos);
      }
    }));
    _subs.add(_player.durationStream.listen((dur) {
      if (mounted) state = state.copyWith(duration: dur ?? Duration.zero);
    }));
    _subs.add(_player.playerStateStream.listen((ps) {
      if (mounted && ps.playing != state.isPlaying) {
        state = state.copyWith(isPlaying: ps.playing);
      }
    }));
    // Ecualizador y visualizador se enlazan a la sesión de audio en cuanto
    // just_audio la publica (no hay que esperar a que termine la canción).
    _subs.add(_player.androidAudioSessionIdStream.listen((id) {
      if (id != null) _attachNative(id);
    }));
  }

  Future<void> _attachNative(int sessionId) async {
    try {
      await _native.setAudioSessionId(sessionId);
      await _native.initEqualizer();
    } catch (e) {
      debugPrint('Audio nativo no disponible: $e');
    }
  }

  /// Carga y reproduce una canción desde un archivo local.
  Future<void> play(Song song) async {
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

    state = state.copyWith(currentSong: song, isPlaying: true);
    // OJO: el Future de play() solo se completa cuando la reproducción
    // termina o se pausa. No se espera, o el resto del método tardaría
    // toda la duración de la canción.
    unawaited(_player.play());
  }

  /// Reproduce una lista de canciones desde un índice.
  Future<void> playSongFromQueue(List<Song> songs, int index) async {
    if (index < 0 || index >= songs.length) return;
    await play(songs[index]);
  }

  /// Canción anterior en la cola.
  Future<void> previous() async {
    // TODO: implementar cola real cuando se agregue playlist
  }

  /// Canción siguiente en la cola.
  Future<void> next() async {
    // TODO: implementar cola real cuando se agregue playlist
  }

  /// Pausa / reanuda.
  Future<void> toggle() async {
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
    await _player.stop();
    await stopVisualizer();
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
    _player.dispose();
    super.dispose();
  }
}

final audioPlayerServiceProvider =
    StateNotifierProvider<AudioPlayerService, AudioPlayerState>((ref) {
  return AudioPlayerService();
});
