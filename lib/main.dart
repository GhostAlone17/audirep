import 'dart:async';
import 'package:audi_rep/app.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/player/audio_handler.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('FLUTTER ERROR: ${details.exception}');
      debugPrint('STACK: ${details.stack}');
    };

    // Segundo plano: notificación, pantalla de bloqueo y audífonos.
    final handler = await AudiRepAudioHandler.start();

    // El ajuste de interrupciones se necesita al crear el reproductor.
    final prefs = AppPreferences();
    final keepPlaying =
        await prefs.getString(AudioPlayerService.keepPlayingPrefKey) == '1';

    // Antes de pintar, para que no parpadee el color por defecto.
    AppTheme.palette =
        AppPalette.byId(await prefs.getString(PaletteNotifier.prefKey));
    // Igual con el modo claro/oscuro: si se eligió "seguir sistema", manda el
    // brillo del teléfono.
    final themeMode = ThemeMode.values.asNameMap()[
            await prefs.getString(ThemeModeNotifier.prefKey)] ??
        ThemeMode.dark;
    AppTheme.brightness = AppTheme.resolve(
      themeMode,
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );

    runApp(
      ProviderScope(
        overrides: [
          appPreferencesProvider.overrideWithValue(prefs),
          audioHandlerProvider.overrideWithValue(handler),
          initialKeepPlayingProvider.overrideWithValue(keepPlaying),
        ],
        child: const AudiRepApp(),
      ),
    );
  }, (error, stack) {
    debugPrint('UNCAUGHT ERROR: $error');
    debugPrint('STACK: $stack');
  });
}
