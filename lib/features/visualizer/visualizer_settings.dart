import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nombres de los estilos de onda, en el orden en que se muestran. Deben
/// coincidir con `VisualizerStyle.name` de cada estilo.
const List<String> visualizerStyleNames = [
  'Barras',
  'Radial',
  'Líquido',
  'Osciloscopio',
  'Espejo neón',
  'Túnel de pulsos',
];

/// Icono de cada estilo para los selectores.
const Map<String, IconData> visualizerStyleIcons = {
  'Barras': Icons.equalizer_rounded,
  'Radial': Icons.blur_circular_rounded,
  'Líquido': Icons.water_rounded,
  'Osciloscopio': Icons.show_chart_rounded,
  'Espejo neón': Icons.flip_rounded,
  'Túnel de pulsos': Icons.track_changes_rounded,
};

const String _styleKey = 'visualizer.style';
const String _orientationKey = 'visualizer.orientation';

/// Estilo de onda elegido (en el reproductor y en Ajustes).
class VisualizerStyleNotifier extends StateNotifier<String> {
  VisualizerStyleNotifier(this._prefs) : super(visualizerStyleNames.first) {
    unawaited(_load());
  }

  final AppPreferences _prefs;
  bool _touched = false;

  Future<void> _load() async {
    var saved = await _prefs.getString(_styleKey);
    if (saved == 'Partículas') saved = 'Líquido'; // se sustituyó
    if (!mounted || _touched || saved == null) return;
    if (visualizerStyleNames.contains(saved)) state = saved;
  }

  void select(String name) {
    if (!visualizerStyleNames.contains(name)) return;
    _touched = true;
    state = name;
    unawaited(_prefs.setString(_styleKey, name));
  }
}

final visualizerStyleProvider =
    StateNotifierProvider<VisualizerStyleNotifier, String>((ref) {
  return VisualizerStyleNotifier(ref.read(appPreferencesProvider));
});

/// Orientación de la pantalla completa de ondas.
enum OrientationLock {
  auto('Giro automático', Icons.screen_rotation_rounded, []),
  portrait('Fija en vertical', Icons.stay_current_portrait_rounded, [
    DeviceOrientation.portraitUp,
  ]),
  landscape('Fija en horizontal', Icons.stay_current_landscape_rounded, [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  const OrientationLock(this.label, this.icon, this.orientations);

  final String label;
  final IconData icon;

  /// Lista vacía = lo que diga el sistema.
  final List<DeviceOrientation> orientations;
}

class OrientationLockNotifier extends StateNotifier<OrientationLock> {
  OrientationLockNotifier(this._prefs) : super(OrientationLock.auto) {
    unawaited(_load());
  }

  final AppPreferences _prefs;
  bool _touched = false;

  Future<void> _load() async {
    final saved = await _prefs.getString(_orientationKey);
    final lock = OrientationLock.values.asNameMap()[saved];
    if (mounted && !_touched && lock != null) state = lock;
  }

  void select(OrientationLock lock) {
    _touched = true;
    state = lock;
    unawaited(_prefs.setString(_orientationKey, lock.name));
  }
}

final orientationLockProvider =
    StateNotifierProvider<OrientationLockNotifier, OrientationLock>((ref) {
  return OrientationLockNotifier(ref.read(appPreferencesProvider));
});
