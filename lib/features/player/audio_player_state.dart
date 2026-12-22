import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/play_queue.dart';

/// Estado de reproducción expuesto a la UI y al visualizador.
class AudioPlayerState {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Song? currentSong;

  /// Hay una canción siguiente en la cola actual.
  final bool hasNext;

  /// Reproducción aleatoria activada.
  final bool shuffle;

  /// Modo de repetición (desactivado, toda la lista o una canción).
  final RepeatSetting repeat;

  /// Ajuste: seguir sonando ante interrupciones (otras apps, avisos).
  final bool keepPlaying;

  /// Detenido desde la notificación o el temporizador: no hay notificación,
  /// pero la canción, su posición y la cola se conservan para retomarlas.
  final bool isStopped;

  /// Último error de reproducción (archivo faltante, formato no soportado...).
  final String? errorMessage;

  const AudioPlayerState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentSong,
    this.hasNext = false,
    this.shuffle = false,
    this.repeat = RepeatSetting.off,
    this.keepPlaying = false,
    this.isStopped = false,
    this.errorMessage,
  });

  AudioPlayerState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    Song? currentSong,
    bool? hasNext,
    bool? shuffle,
    RepeatSetting? repeat,
    bool? keepPlaying,
    bool? isStopped,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentSong: currentSong ?? this.currentSong,
      hasNext: hasNext ?? this.hasNext,
      shuffle: shuffle ?? this.shuffle,
      repeat: repeat ?? this.repeat,
      keepPlaying: keepPlaying ?? this.keepPlaying,
      isStopped: isStopped ?? this.isStopped,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
