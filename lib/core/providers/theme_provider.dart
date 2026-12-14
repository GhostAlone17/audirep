import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tema (paleta de colores) elegido por el usuario.
class PaletteNotifier extends StateNotifier<AppPalette> {
  PaletteNotifier(this._prefs) : super(AppTheme.palette);

  /// Clave en preferencias; `main()` la lee antes de pintar.
  static const String prefKey = 'theme.palette';

  final AppPreferences _prefs;

  void select(AppPalette palette) {
    AppTheme.palette = palette; // antes de avisar: la UI la lee al repintar
    state = palette;
    unawaited(_prefs.setString(prefKey, palette.id));
  }
}

final paletteProvider =
    StateNotifierProvider<PaletteNotifier, AppPalette>((ref) {
  return PaletteNotifier(ref.read(appPreferencesProvider));
});
