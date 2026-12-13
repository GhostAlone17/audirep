import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Estado del ecualizador.
class EqualizerState {
  final List<double> bands;
  final bool isEnabled;
  final int strength;
  final bool isInitialized;
  final String presetName;
  final int? sessionId;

  const EqualizerState({
    this.bands = const [],
    this.isEnabled = true,
    this.strength = 0,
    this.isInitialized = false,
    this.presetName = 'Personalizado',
    this.sessionId,
  });

  EqualizerState copyWith({
    List<double>? bands,
    bool? isEnabled,
    int? strength,
    bool? isInitialized,
    String? presetName,
    int? sessionId,
  }) {
    return EqualizerState(
      bands: bands ?? this.bands,
      isEnabled: isEnabled ?? this.isEnabled,
      strength: strength ?? this.strength,
      isInitialized: isInitialized ?? this.isInitialized,
      presetName: presetName ?? this.presetName,
      sessionId: sessionId ?? this.sessionId,
    );
  }
}

/// Notificador del ecualizador.
class EqualizerNotifier extends StateNotifier<EqualizerState> {
  EqualizerNotifier() : super(const EqualizerState());

  void init() {
    state = state.copyWith(
      bands: List.filled(5, 0.0),
      isEnabled: true,
      strength: 0,
      isInitialized: true,
      presetName: 'Personalizado',
    );
  }

  void setEnabled(bool enabled) {
    state = state.copyWith(isEnabled: enabled);
  }

  void setBandLevel(int band, double level) {
    final bands = List<double>.from(state.bands);
    if (band < bands.length) {
      bands[band] = level;
      state = state.copyWith(bands: bands, presetName: 'Personalizado');
    }
  }

  void setStrength(int strength) {
    state = state.copyWith(strength: strength);
  }

  void applyPreset(String preset) {
    final bands = List<double>.filled(state.bands.length, 0.0);
    switch (preset) {
      case 'Bajos':
        for (int i = 0; i < bands.length; i++) {
          bands[i] = i < bands.length ~/ 2 ? 300.0 : -150.0;
        }
        break;
      case 'Rock':
        for (int i = 0; i < bands.length; i++) {
          bands[i] = i.isEven ? 200.0 : -100.0;
        }
        break;
      case 'Pop':
        for (int i = 0; i < bands.length; i++) {
          bands[i] = i > bands.length ~/ 2 ? 150.0 : 0.0;
        }
        break;
      case 'Jazz':
        for (int i = 0; i < bands.length; i++) {
          bands[i] = i.isEven ? 100.0 : -50.0;
        }
        break;
      case 'Clásica':
        for (int i = 0; i < bands.length; i++) {
          bands[i] = i < 2 ? 50.0 : i > 3 ? 50.0 : 100.0;
        }
        break;
      default:
        break;
    }
    state = state.copyWith(bands: bands, presetName: preset);
  }

  void reset() {
    state = state.copyWith(
      bands: List.filled(state.bands.length, 0.0),
      strength: 0,
      presetName: 'Personalizado',
    );
  }
}

final equalizerProvider =
    StateNotifierProvider<EqualizerNotifier, EqualizerState>((ref) {
  return EqualizerNotifier();
});
