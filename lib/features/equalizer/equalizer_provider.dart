import 'dart:async';
import 'dart:convert';

import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Frecuencias centrales (Hz) de las bandas que se muestran.
const List<int> eqFrequencies = [60, 230, 910, 3600, 14000];

/// Máximo realce o recorte por banda, en decibelios.
const double eqMaxDb = 12;

/// Nombre de la curva que ajusta el usuario a mano.
const String eqCustomPreset = 'Personalizado';

/// Preajustes: decibelios para cada banda de [eqFrequencies].
const Map<String, List<double>> eqPresets = {
  'Plano': [0, 0, 0, 0, 0],
  'Más graves': [6, 4, 0, 0, 0],
  'Graves profundos': [9, 3, -2, 0, 1],
  'Más agudos': [0, 0, 0, 4, 6],
  'Voz': [-3, -1, 4, 3, -1],
  'Rock': [5, 2, -2, 2, 5],
  'Pop': [-1, 2, 4, 2, -1],
  'Jazz': [3, 1, -1, 2, 3],
  'Clásica': [4, 2, -1, 2, 3],
  'Electrónica': [6, 2, 0, 3, 5],
  'Hip hop': [7, 4, -1, 1, 3],
  'Reggaetón': [8, 5, -1, 1, 4],
  'Acústico': [3, 1, 1, 2, 2],
  'Volumen bajo': [6, 2, -1, 2, 5],
};

/// Estado del ecualizador.
class EqualizerState {
  /// Decibelios de cada banda.
  final List<double> gains;

  /// Última curva hecha a mano (para volver a ella).
  final List<double> custom;
  final bool isEnabled;

  /// Refuerzo de graves, 0 - 1000.
  final int bass;

  /// Sonido envolvente, 0 - 1000.
  final int surround;
  final String presetName;

  /// Ya se leyó lo guardado.
  final bool isInitialized;

  const EqualizerState({
    this.gains = const [0, 0, 0, 0, 0],
    this.custom = const [0, 0, 0, 0, 0],
    this.isEnabled = true,
    this.bass = 0,
    this.surround = 0,
    this.presetName = 'Plano',
    this.isInitialized = false,
  });

  EqualizerState copyWith({
    List<double>? gains,
    List<double>? custom,
    bool? isEnabled,
    int? bass,
    int? surround,
    String? presetName,
    bool? isInitialized,
  }) {
    return EqualizerState(
      gains: gains ?? this.gains,
      custom: custom ?? this.custom,
      isEnabled: isEnabled ?? this.isEnabled,
      bass: bass ?? this.bass,
      surround: surround ?? this.surround,
      presetName: presetName ?? this.presetName,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }

  Map<String, dynamic> toJson() => {
        'gains': gains,
        'custom': custom,
        'enabled': isEnabled,
        'bass': bass,
        'surround': surround,
        'preset': presetName,
      };

  /// Lee lo guardado; lo que falte o no sirva queda con su valor por defecto.
  factory EqualizerState.fromJson(Map<String, dynamic> json) {
    List<double>? bands(Object? raw) {
      if (raw is! List || raw.length != eqFrequencies.length) return null;
      if (raw.any((v) => v is! num)) return null;
      return [
        for (final v in raw)
          (v as num).toDouble().clamp(-eqMaxDb, eqMaxDb).toDouble(),
      ];
    }

    int strength(Object? raw) =>
        raw is num ? raw.toInt().clamp(0, 1000).toInt() : 0;

    return const EqualizerState().copyWith(
      gains: bands(json['gains']),
      custom: bands(json['custom']),
      isEnabled: json['enabled'] is bool ? json['enabled'] as bool : null,
      bass: strength(json['bass']),
      surround: strength(json['surround']),
      presetName: json['preset'] is String ? json['preset'] as String : null,
    );
  }
}

/// Notificador del ecualizador: aplica cada cambio al audio y lo guarda.
class EqualizerNotifier extends StateNotifier<EqualizerState> {
  EqualizerNotifier({AppPreferences? prefs, AudioNativeBridge? native})
      : _prefs = prefs,
        _native = native ?? AudioNativeBridge(),
        super(const EqualizerState()) {
    unawaited(_load());
  }

  static const String _prefKey = 'equalizer.settings';

  final AppPreferences? _prefs;
  final AudioNativeBridge _native;
  Timer? _saveTimer;
  bool _touched = false;

  Future<void> _load() async {
    var loaded = const EqualizerState();
    try {
      final raw = await _prefs?.getString(_prefKey);
      if (raw != null) {
        loaded = EqualizerState.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (e) {
      debugPrint('No se pudo leer el ecualizador: $e');
    }
    if (!mounted) return;
    // Si el usuario ya cambió algo mientras se leía, manda lo suyo.
    state = (_touched ? state : loaded).copyWith(isInitialized: true);
    await _apply();
  }

  void setEnabled(bool enabled) => _update(state.copyWith(isEnabled: enabled));

  void setBandLevel(int band, double db) {
    if (band < 0 || band >= state.gains.length) return;
    final gains = List<double>.of(state.gains);
    gains[band] = db.clamp(-eqMaxDb, eqMaxDb).toDouble();
    _update(state.copyWith(
      gains: gains,
      custom: gains,
      presetName: eqCustomPreset,
    ));
  }

  void applyPreset(String name) {
    final gains = name == eqCustomPreset ? state.custom : eqPresets[name];
    if (gains == null) return;
    _update(state.copyWith(gains: List.of(gains), presetName: name));
  }

  void setBass(int value) => _update(state.copyWith(bass: value));

  void setSurround(int value) => _update(state.copyWith(surround: value));

  /// Todo plano; la curva personalizada se conserva.
  void reset() => _update(state.copyWith(
        gains: List.of(eqPresets['Plano']!),
        presetName: 'Plano',
        bass: 0,
        surround: 0,
      ));

  void _update(EqualizerState next) {
    _touched = true;
    state = next;
    unawaited(_apply());
    // Los deslizadores cambian muchas veces seguidas: se guarda al parar.
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _save);
  }

  void _save() {
    unawaited(_prefs?.setString(_prefKey, jsonEncode(state.toJson())));
  }

  Future<void> _apply() async {
    try {
      await _native.setAudioEffects(
        enabled: state.isEnabled,
        frequencies: eqFrequencies,
        levels: [for (final db in state.gains) (db * 100).round()],
        bass: state.bass,
        surround: state.surround,
      );
    } catch (e) {
      debugPrint('Ecualizador no disponible: $e');
    }
  }

  @override
  void dispose() {
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      _save();
    }
    super.dispose();
  }
}

final equalizerProvider =
    StateNotifierProvider<EqualizerNotifier, EqualizerState>((ref) {
  return EqualizerNotifier(prefs: ref.read(appPreferencesProvider));
});
