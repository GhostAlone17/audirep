import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/features/widget/widget_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nombres de los estilos de onda, en el orden en que se muestran. Deben
/// coincidir con `VisualizerStyle.name` de cada estilo. Los primeros 21 van
/// en el grupo "Reactivas" y los últimos 5 en "Descanso"
/// (`visualizerStyleGroups`).
const List<String> visualizerStyleNames = [
  'Barras',
  'Espejo neón',
  'Bloques retro',
  'Picos',
  'Onda clásica',
  'Osciloscopio',
  'Líquido',
  'Montaña',
  'Cuerdas',
  'Rayos',
  'Radial',
  'Túnel de pulsos',
  'Altavoz',
  'Rejilla elástica',
  'Hélice',
  'Horizonte neón',
  'Autopista',
  'Mástil neón',
  'Órbita de notas',
  'VU clásico',
  'Tablero clásico',
  'Aurora',
  'Marea',
  'Luciérnagas',
  'Orbe',
  'Seda',
];

/// Icono de cada estilo para los selectores.
const Map<String, IconData> visualizerStyleIcons = {
  'Barras': Icons.equalizer_rounded,
  'Radial': Icons.blur_circular_rounded,
  'Líquido': Icons.water_rounded,
  'Osciloscopio': Icons.show_chart_rounded,
  'Espejo neón': Icons.flip_rounded,
  'Túnel de pulsos': Icons.track_changes_rounded,
  'Bloques retro': Icons.dashboard_rounded,
  'Onda clásica': Icons.space_bar_rounded,
  'Horizonte neón': Icons.electric_bolt_rounded,
  'Picos': Icons.trending_up_rounded,
  'Montaña': Icons.terrain_rounded,
  'VU clásico': Icons.speed_rounded,
  'Tablero clásico': Icons.adjust_rounded,
  'Autopista': Icons.add_road_rounded,
  'Mástil neón': Icons.queue_music_rounded,
  'Órbita de notas': Icons.donut_large_rounded,
  'Cuerdas': Icons.horizontal_rule_rounded,
  'Rejilla elástica': Icons.grid_4x4_rounded,
  'Altavoz': Icons.speaker_rounded,
  'Hélice': Icons.all_inclusive_rounded,
  'Rayos': Icons.flash_on_rounded,
  'Aurora': Icons.blur_on_rounded,
  'Marea': Icons.waves_rounded,
  'Luciérnagas': Icons.scatter_plot_rounded,
  'Orbe': Icons.brightness_1_rounded,
  'Seda': Icons.timeline_rounded,
};

const String _styleKey = 'visualizer.style';
const String _orientationKey = 'visualizer.orientation';

/// Estilos agrupados para los selectores (hoja del reproductor y Ajustes).
/// La unión de los dos grupos debe ser exactamente `visualizerStyleNames`.
const Map<String, List<String>> visualizerStyleGroups = {
  'Reactivas': [
    'Barras',
    'Espejo neón',
    'Bloques retro',
    'Picos',
    'Onda clásica',
    'Osciloscopio',
    'Líquido',
    'Montaña',
    'Cuerdas',
    'Rayos',
    'Radial',
    'Túnel de pulsos',
    'Altavoz',
    'Rejilla elástica',
    'Hélice',
    'Horizonte neón',
    'Autopista',
    'Mástil neón',
    'Órbita de notas',
    'VU clásico',
    'Tablero clásico',
  ],
  'Descanso': [
    'Aurora',
    'Marea',
    'Luciérnagas',
    'Orbe',
    'Seda',
  ],
};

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
    if (saved == 'Espectro neón') saved = 'Horizonte neón'; // se sustituyó
    if (saved == 'Ráfagas') saved = 'Horizonte neón'; // se sustituyó
    if (!mounted || _touched || saved == null) return;
    if (visualizerStyleNames.contains(saved)) state = saved;
  }

  void select(String name) {
    if (!visualizerStyleNames.contains(name)) return;
    _touched = true;
    state = name;
    unawaited(_prefs.setString(_styleKey, name));
    // El widget de onda (W2) muestra el estilo elegido.
    WidgetBridge.instance.setStyle(name);
  }
}

final visualizerStyleProvider =
    StateNotifierProvider<VisualizerStyleNotifier, String>((ref) {
  return VisualizerStyleNotifier(ref.read(appPreferencesProvider));
});

/// Orientación de la pantalla completa de ondas.
enum OrientationLock {
  auto('Automático', Icons.screen_rotation_rounded, []),
  portrait('Vertical', Icons.stay_current_portrait_rounded, [
    DeviceOrientation.portraitUp,
  ]),
  landscape('Horizontal', Icons.stay_current_landscape_rounded, [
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
