import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Modos de reproducción disponibles.
enum PlaybackMode { order, shuffle, repeatOne, repeatAll, oneAndStop }

/// Estado del reproductor.
class PlayerState {
  final Song? currentSong;
  final List<Song> queue;
  final int currentIndex;
  final bool isPlaying;
  final PlaybackMode mode;
  final Duration position;
  final Duration duration;

  const PlayerState({
    this.currentSong,
    this.queue = const [],
    this.currentIndex = 0,
    this.isPlaying = false,
    this.mode = PlaybackMode.order,
    this.position = Duration.zero,
    this.duration = Duration.zero,
  });

  PlayerState copyWith({
    Song? currentSong,
    List<Song>? queue,
    int? currentIndex,
    bool? isPlaying,
    PlaybackMode? mode,
    Duration? position,
    Duration? duration,
  }) {
    return PlayerState(
      currentSong: currentSong ?? this.currentSong,
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      mode: mode ?? this.mode,
      position: position ?? this.position,
      duration: duration ?? this.duration,
    );
  }
}

/// Controlador del reproductor (Riverpod).
/// La UI habla con este controlador, nunca con `just_audio` directamente.
class PlayerController extends StateNotifier<PlayerState> {
  PlayerController() : super(const PlayerState());

  /// Setea la cola y comienza a reproducir la primera canción.
  void setQueue(List<Song> songs, {int startIndex = 0}) {
    if (songs.isEmpty) return;
    final song = songs[startIndex];
    state = state.copyWith(
      queue: songs,
      currentIndex: startIndex,
      currentSong: song,
      isPlaying: true,
    );
    // Aquí se conectaría con just_audio para cargar y reproducir.
  }

  /// Reproduce / pausa.
  void togglePlayback() {
    state = state.copyWith(isPlaying: !state.isPlaying);
  }

  /// Pasa a la siguiente canción respetando el modo.
  void next() {
    final queue = state.queue;
    if (queue.isEmpty) return;

    int nextIndex;
    switch (state.mode) {
      case PlaybackMode.shuffle:
        nextIndex = (DateTime.now().millisecond % queue.length);
      case PlaybackMode.repeatOne:
        nextIndex = state.currentIndex;
      default: // order, repeatAll, oneAndStop
        nextIndex = state.currentIndex + 1;
        if (nextIndex >= queue.length) {
          if (state.mode == PlaybackMode.repeatAll) {
            nextIndex = 0;
          } else if (state.mode == PlaybackMode.oneAndStop) {
            state = state.copyWith(isPlaying: false);
            return;
          } else {
            return;
          }
        }
    }

    final song = queue[nextIndex];
    state = state.copyWith(
      currentIndex: nextIndex,
      currentSong: song,
      isPlaying: true,
    );
  }

  /// Vuelve a la canción anterior.
  void previous() {
    final queue = state.queue;
    if (queue.isEmpty) return;
    final prevIndex = (state.currentIndex - 1).remainder(queue.length);
    if (prevIndex < 0) return;
    final song = queue[prevIndex];
    state = state.copyWith(
      currentIndex: prevIndex,
      currentSong: song,
      isPlaying: true,
    );
  }

  /// Cambia el modo de reproducción.
  void setMode(PlaybackMode mode) {
    state = state.copyWith(mode: mode);
  }

  /// Actualiza la posición de reproducción (llamado desde el nativo o just_audio).
  void setPosition(Duration position) {
    state = state.copyWith(position: position);
  }

  /// Actualiza la duración total.
  void setDuration(Duration duration) {
    state = state.copyWith(duration: duration);
  }
}

final playerControllerProvider =
    StateNotifierProvider<PlayerController, PlayerState>((ref) {
  return PlayerController();
});
