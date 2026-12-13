import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Configuración de gapless playback y crossfade.
class PlaybackConfig {
  final bool gaplessEnabled;
  final bool crossfadeEnabled;
  final Duration crossfadeDuration;
  final bool normalizeVolume;

  const PlaybackConfig({
    this.gaplessEnabled = true,
    this.crossfadeEnabled = false,
    this.crossfadeDuration = const Duration(seconds: 5),
    this.normalizeVolume = true,
  });

  PlaybackConfig copyWith({
    bool? gaplessEnabled,
    bool? crossfadeEnabled,
    Duration? crossfadeDuration,
    bool? normalizeVolume,
  }) {
    return PlaybackConfig(
      gaplessEnabled: gaplessEnabled ?? this.gaplessEnabled,
      crossfadeEnabled: crossfadeEnabled ?? this.crossfadeEnabled,
      crossfadeDuration: crossfadeDuration ?? this.crossfadeDuration,
      normalizeVolume: normalizeVolume ?? this.normalizeVolume,
    );
  }
}

/// Notificador de configuración de reproducción.
class PlaybackConfigNotifier extends StateNotifier<PlaybackConfig> {
  PlaybackConfigNotifier() : super(const PlaybackConfig());

  void setGapless(bool enabled) {
    state = state.copyWith(gaplessEnabled: enabled);
  }

  void setCrossfade(bool enabled) {
    state = state.copyWith(crossfadeEnabled: enabled);
  }

  void setCrossfadeDuration(Duration duration) {
    state = state.copyWith(crossfadeDuration: duration);
  }

  void setNormalize(bool enabled) {
    state = state.copyWith(normalizeVolume: enabled);
  }
}

final playbackConfigProvider =
    StateNotifierProvider<PlaybackConfigNotifier, PlaybackConfig>((ref) {
  return PlaybackConfigNotifier();
});
