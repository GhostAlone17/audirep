import 'dart:async';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Modos del sleep timer.
enum SleepTimerMode { none, minutes15, minutes30, minutes45, minutes60, custom }

/// Estado del sleep timer.
class SleepTimerState {
  final SleepTimerMode mode;
  final Duration remaining;
  final bool isActive;
  final DateTime? endTime;

  const SleepTimerState({
    this.mode = SleepTimerMode.none,
    this.remaining = Duration.zero,
    this.isActive = false,
    this.endTime,
  });

  SleepTimerState copyWith({
    SleepTimerMode? mode,
    Duration? remaining,
    bool? isActive,
    DateTime? endTime,
  }) {
    return SleepTimerState(
      mode: mode ?? this.mode,
      remaining: remaining ?? this.remaining,
      isActive: isActive ?? this.isActive,
      endTime: endTime ?? this.endTime,
    );
  }
}

/// Controlador del sleep timer.
class SleepTimerNotifier extends StateNotifier<SleepTimerState> {
  final Ref _ref;
  Timer? _timer;

  SleepTimerNotifier(this._ref) : super(const SleepTimerState());

  /// Inicia el sleep timer con un modo predefinido.
  void start(SleepTimerMode mode) {
    final minutes = switch (mode) {
      SleepTimerMode.minutes15 => 15,
      SleepTimerMode.minutes30 => 30,
      SleepTimerMode.minutes45 => 45,
      SleepTimerMode.minutes60 => 60,
      _ => 0,
    };
    if (minutes > 0) startMinutes(minutes);
  }

  /// Detiene la música dentro de [minutes] minutos exactos.
  void startMinutes(int minutes) {
    if (minutes <= 0) return;
    _timer?.cancel();
    final mode = switch (minutes) {
      15 => SleepTimerMode.minutes15,
      30 => SleepTimerMode.minutes30,
      45 => SleepTimerMode.minutes45,
      60 => SleepTimerMode.minutes60,
      _ => SleepTimerMode.custom,
    };

    final duration = Duration(minutes: minutes);
    final endTime = DateTime.now().add(duration);

    state = state.copyWith(
      mode: mode,
      remaining: duration,
      isActive: true,
      endTime: endTime,
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = endTime.difference(DateTime.now());
      if (remaining.inSeconds <= 0) {
        timer.cancel();
        state = state.copyWith(
          mode: SleepTimerMode.none,
          remaining: Duration.zero,
          isActive: false,
          endTime: null,
        );
        // Disparar acción de parada en el provider del player
        _ref.read(audioPlayerServiceProvider.notifier).stop();
      } else {
        state = state.copyWith(remaining: remaining);
      }
    });
  }

  /// Detiene el sleep timer.
  void stop() {
    _timer?.cancel();
    state = const SleepTimerState();
  }

  /// Pausa/reanuda el sleep timer.
  void togglePause() {
    if (!state.isActive) return;
    if (_timer?.isActive ?? false) {
      _timer?.cancel();
      state = state.copyWith(isActive: false);
    } else {
      // Reanudar
      final remaining = state.remaining;
      final endTime = DateTime.now().add(remaining);
      state = state.copyWith(isActive: true, endTime: endTime);

      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final rem = endTime.difference(DateTime.now());
        if (rem.inSeconds <= 0) {
          timer.cancel();
          state = const SleepTimerState();
          _ref.read(audioPlayerServiceProvider.notifier).stop();
        } else {
          state = state.copyWith(remaining: rem);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final sleepTimerProvider =
    StateNotifierProvider<SleepTimerNotifier, SleepTimerState>((ref) {
  return SleepTimerNotifier(ref);
});
