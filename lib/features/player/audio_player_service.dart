import 'dart:async';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// Estado de reproducción expuesto a la UI y al visualizador.
class AudioPlayerState {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Song? currentSong;

  const AudioPlayerState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentSong,
  });

  AudioPlayerState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    Song? currentSong,
  }) {
    return AudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentSong: currentSong ?? this.currentSong,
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

  int? _androidSessionId;
  Timer? _positionDebounce;

  AudioPlayerService() : super(const AudioPlayerState()) {
    // Limit position updates to avoid rebuilding UI on every tick.
    _player.positionStream.listen((pos) {
      _positionDebounce?.cancel();
      _positionDebounce = Timer(const Duration(milliseconds: 250), () {
        if (mounted) {
          state = state.copyWith(position: pos);
        }
      });
    });
    _player.durationStream.listen((dur) {
      if (mounted) {
        state = state.copyWith(duration: dur ?? Duration.zero);
      }
    });
    _player.playerStateStream.listen((ps) {
      if (mounted) {
        state = state.copyWith(isPlaying: ps.playing);
      }
    });
  }

  /// Carga y reproduce una canción desde un archivo local.
  Future<void> play(Song song) async {
    try {
      await _player.setFilePath(song.data);
    } catch (e) {
      // Fallback: try as asset if file path fails
      try {
        await _player.setAsset(song.data);
      } catch (_) {
        return;
      }
    }
    await _player.play();

    _androidSessionId = _player.androidAudioSessionId;

    if (_androidSessionId != null) {
      await _native.setAudioSessionId(_androidSessionId!);
      await _native.initEqualizer();
    }

    state = state.copyWith(currentSong: song, isPlaying: true);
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
      await _player.play();
    }
    state = state.copyWith(isPlaying: _player.playing);
  }

  /// Busca a una posición.
  Future<void> seek(Duration position) async {
    await _player.seek(position);
    // Update position immediately after seek for responsive UI.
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
    await _native.startVisualizer();
  }

  /// Detiene el visualizador.
  Future<void> stopVisualizer() async {
    await _native.stopVisualizer();
  }

  /// Stream de datos FFT listo para pintar en `CustomPainter`.
  Stream<List<double>> get visualizerStream => _native.visualizerStream;

  @override
  void dispose() {
    _positionDebounce?.cancel();
    _native.dispose();
    _player.dispose();
    super.dispose();
  }
}

final audioPlayerServiceProvider =
    StateNotifierProvider<AudioPlayerService, AudioPlayerState>((ref) {
  return AudioPlayerService();
});
