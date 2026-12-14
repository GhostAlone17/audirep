import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:audi_rep/features/library/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Widget raíz de la aplicación.
class AudiRepApp extends ConsumerStatefulWidget {
  const AudiRepApp({super.key});

  @override
  ConsumerState<AudiRepApp> createState() => _AudiRepAppState();
}

class _AudiRepAppState extends ConsumerState<AudiRepApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Con "Seguir sistema", al cambiar el brillo del teléfono cambia el tema.
  @override
  void didChangePlatformBrightness() {
    ref.read(themeModeProvider.notifier).syncPlatformBrightness();
    setState(() {});
    _scheduleRebuildAll();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(paletteProvider);
    final mode = ref.watch(themeModeProvider);
    // Crea el ecualizador al abrir la app, para que lo guardado se aplique
    // sin tener que entrar en su pantalla.
    ref.watch(equalizerProvider.select((s) => s.isInitialized));
    // Las pantallas leen AppTheme.* directamente: al cambiar de paleta o de
    // modo hay que repintarlas todas (sin perder la navegación ni el estado).
    ref.listen(paletteProvider, (_, __) => _scheduleRebuildAll());
    ref.listen(themeModeProvider, (_, __) => _scheduleRebuildAll());

    final effective = AppTheme.resolve(
      mode,
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
    if (AppTheme.brightness != effective) {
      AppTheme.brightness = effective;
      _scheduleRebuildAll();
    }

    return MaterialApp(
      title: 'Audi Rep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: mode,
      home: const LibraryScreen(),
    );
  }

  /// Repinta toda la pantalla conservando su estado y su navegación.
  void _scheduleRebuildAll() {
    if (!mounted) return;
    final element = context as Element;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (element.mounted) _rebuildAll(element);
    });
  }

  static void _rebuildAll(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_rebuildAll);
  }
}
