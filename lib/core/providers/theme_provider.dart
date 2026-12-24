import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tema (paleta de colores) elegido por el usuario.
class PaletteNotifier extends StateNotifier<AppPalette> {
  PaletteNotifier(this._prefs) : super(AppTheme.palette) {
    if (state.isCustom) lastCustom = state.customRgb;
    unawaited(_loadLastCustom());
  }

  /// Clave en preferencias; `main()` la lee antes de pintar.
  static const String prefKey = 'theme.palette';

  /// Último color personalizado, para que el círculo "Personalizado" lo
  /// muestre aunque se haya elegido otra paleta.
  static const String lastCustomKey = 'theme.customLast';

  final AppPreferences _prefs;

  /// Último color personalizado elegido (0xRRGGBB).
  int lastCustom = AppPalette.defaultCustomRgb;

  Future<void> _loadLastCustom() async {
    final saved = await _prefs.getString(lastCustomKey);
    final rgb = saved == null ? null : int.tryParse(saved, radix: 16);
    if (rgb != null && mounted && !state.isCustom) lastCustom = rgb;
  }

  /// Aplica la paleta. Con [save] en false solo la muestra (mientras se
  /// arrastra el selector de color); [save] guarda la que esté activa.
  void select(AppPalette palette, {bool save = true}) {
    AppTheme.palette = palette; // antes de avisar: la UI la lee al repintar
    if (palette.isCustom) lastCustom = palette.customRgb;
    state = palette;
    if (save) this.save();
  }

  /// Guarda la paleta activa (y el último color personalizado).
  void save() {
    unawaited(_prefs.setString(prefKey, state.id));
    if (state.isCustom) {
      unawaited(_prefs.setString(
        lastCustomKey,
        state.customRgb.toRadixString(16).padLeft(6, '0'),
      ));
    }
  }
}

final paletteProvider =
    StateNotifierProvider<PaletteNotifier, AppPalette>((ref) {
  return PaletteNotifier(ref.read(appPreferencesProvider));
});

/// Modo claro/oscuro: claro, oscuro o el que diga el sistema.
///
/// El brillo efectivo se guarda en `AppTheme.brightness` al seleccionar, para
/// que las pantallas que leen `AppTheme.*` directamente no dependan de un
/// rebuild del `MaterialApp`.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._prefs) : super(ThemeMode.dark) {
    unawaited(_load());
  }

  /// Clave en preferencias; `main()` la lee antes de pintar.
  static const String prefKey = 'theme.mode';

  final AppPreferences _prefs;

  /// true = el usuario ya eligió: no se pisa con lo guardado.
  bool _touched = false;

  Future<void> _load() async {
    final saved = await _prefs.getString(prefKey);
    if (saved == null || !mounted || _touched) return;
    final mode = ThemeMode.values.asNameMap()[saved];
    if (mode != null) {
      state = mode;
      AppTheme.brightness = AppTheme.resolve(mode, _platformBrightness());
    }
  }

  static Brightness _platformBrightness() {
    return WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }

  void select(ThemeMode mode) {
    _touched = true;
    state = mode;
    AppTheme.brightness = AppTheme.resolve(mode, _platformBrightness());
    unawaited(_prefs.setString(prefKey, mode.name));
  }

  /// El sistema cambió de claro a oscuro (o al revés) mientras seguía en
  /// "Seguir sistema": hay que actualizar el brillo efectivo.
  void syncPlatformBrightness() {
    if (state != ThemeMode.system) return;
    AppTheme.brightness = AppTheme.resolve(state, _platformBrightness());
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.read(appPreferencesProvider));
});
