import 'package:flutter_riverpod/flutter_riverpod.dart';

class EqualizerState {
  final List<double> bandLevelsDb;
  final bool bassBoostEnabled;
  final int bassBoostStrength;
  final bool virtualizerEnabled;
  final bool isInitialized;
  final int bandCount;
  final List<int> bandRange;

  const EqualizerState({
    this.bandLevelsDb = const [],
    this.bassBoostEnabled = false,
    this.bassBoostStrength = 0,
    this.virtualizerEnabled = false,
    this.isInitialized = false,
    this.bandCount = 0,
    this.bandRange = const [-15000, 15000],
  });

  EqualizerState copyWith({
    List<double>? bandLevelsDb,
    bool? bassBoostEnabled,
    int? bassBoostStrength,
    bool? virtualizerEnabled,
    bool? isInitialized,
    int? bandCount,
    List<int>? bandRange,
  }) {
    return EqualizerState(
      bandLevelsDb: bandLevelsDb ?? this.bandLevelsDb,
      bassBoostEnabled: bassBoostEnabled ?? this.bassBoostEnabled,
      bassBoostStrength: bassBoostStrength ?? this.bassBoostStrength,
      virtualizerEnabled: virtualizerEnabled ?? this.virtualizerEnabled,
      isInitialized: isInitialized ?? this.isInitialized,
      bandCount: bandCount ?? this.bandCount,
      bandRange: bandRange ?? this.bandRange,
    );
  }
}

class EqualizerNotifier extends StateNotifier<EqualizerState> {
  EqualizerNotifier() : super(const EqualizerState());

  Future<void> init() async {
    // Simular inicialización con 5 bandas
    state = state.copyWith(
      bandCount: 5,
      bandRange: const [-15000, 15000],
      bandLevelsDb: List.filled(5, 0.0),
      isInitialized: true,
    );
  }

  Future<void> setBandLevel(int band, double db) async {
    final levels = List<double>.from(state.bandLevelsDb);
    if (band < levels.length) {
      levels[band] = db;
      state = state.copyWith(bandLevelsDb: levels);
    }
  }

  Future<void> toggleBassBoost() async {
    state = state.copyWith(bassBoostEnabled: !state.bassBoostEnabled);
  }

  Future<void> setBassBoostStrength(int strength) async {
    state = state.copyWith(bassBoostStrength: strength);
  }

  Future<void> toggleVirtualizer() async {
    state = state.copyWith(virtualizerEnabled: !state.virtualizerEnabled);
  }

  Future<void> applyPreset(String preset) async {
    final levels = List<double>.filled(state.bandCount, 0.0);
    switch (preset) {
      case 'Bajos':
        for (int i = 0; i < levels.length; i++) {
          levels[i] = i < levels.length ~/ 2 ? 6.0 : -3.0;
        }
        break;
      case 'Rock':
        for (int i = 0; i < levels.length; i++) {
          levels[i] = i.isEven ? 4.0 : -2.0;
        }
        break;
      case 'Pop':
        for (int i = 0; i < levels.length; i++) {
          levels[i] = i > levels.length ~/ 2 ? 3.0 : 0.0;
        }
        break;
      default:
        break;
    }
    state = state.copyWith(bandLevelsDb: levels);
  }
}

final equalizerProvider =
    StateNotifierProvider<EqualizerNotifier, EqualizerState>((ref) {
  return EqualizerNotifier();
});
