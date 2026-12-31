import 'dart:async';
import 'dart:io' show Platform;
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/player/audio_handler.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/startup/startup_gate.dart';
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

    final prefs = AppPreferences();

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

    // La pantalla de carga sale ya, con el tema elegido; los servicios
    // arrancan mientras tanto.
    final boot = _startServices(prefs);
    runApp(StartupGate(boot: boot));
    unawaited(boot.then(_restoreSession));
  }, (error, stack) {
    debugPrint('UNCAUGHT ERROR: $error');
    debugPrint('STACK: $stack');
  });
}

Future<ProviderContainer> _startServices(AppPreferences prefs) async {
  // Segundo plano: notificación, pantalla de bloqueo y audífonos.
  final handler = await AudiRepAudioHandler.start();

  // El ajuste de interrupciones se necesita al crear el reproductor.
  final keepPlaying =
      await prefs.getString(AudioPlayerService.keepPlayingPrefKey) == '1';

  return ProviderContainer(
    overrides: [
      appPreferencesProvider.overrideWithValue(prefs),
      audioHandlerProvider.overrideWithValue(handler),
      initialKeepPlayingProvider.overrideWithValue(keepPlaying),
    ],
  );
}

/// Deja lista la última sesión sin depender de ninguna pantalla: un toque en
/// el widget puede arrancar la app sin abrirla.
Future<void> _restoreSession(ProviderContainer container) async {
  if (!Platform.isAndroid) return;
  try {
    // Crear el reproductor también lo conecta con los botones del sistema.
    final player = container.read(audioPlayerServiceProvider.notifier);
    await container.read(libraryProvider.notifier).loadFromDatabase();
    await player.restoreLastSession(container.read(libraryProvider).songs);
  } catch (e) {
    debugPrint('Sesión no restaurada al arrancar: $e');
  }
}
