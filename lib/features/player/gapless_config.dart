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

  void toggleGapless() {
    state = state.copyWith(gaplessEnabled: !state.gaplessEnabled);
  }

  void toggleCrossfade() {
    state = state.copyWith(crossfadeEnabled: !state.crossfadeEnabled);
  }

  void setCrossfadeDuration(Duration duration) {
    state = state.copyWith(crossfadeDuration: duration);
  }

  void toggleNormalizeVolume() {
    state = state.copyWith(normalizeVolume: !state.normalizeVolume);
  }
}

final playbackConfigProvider =
    StateNotifierProvider<PlaybackConfigNotifier, PlaybackConfig>((ref) {
  return PlaybackConfigNotifier();
});
