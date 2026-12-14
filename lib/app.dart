import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:audi_rep/features/library/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Widget raíz de la aplicación.
class AudiRepApp extends ConsumerWidget {
  const AudiRepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(paletteProvider);
    // Crea el ecualizador al abrir la app, para que lo guardado se aplique
    // sin tener que entrar en su pantalla.
    ref.watch(equalizerProvider.select((s) => s.isInitialized));
    // Las pantallas leen AppTheme.* directamente: al cambiar de paleta hay que
    // repintarlas todas (sin perder la navegación ni el estado).
    ref.listen(paletteProvider, (_, __) => _rebuildAll(context as Element));

    return MaterialApp(
      title: 'Audi Rep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const LibraryScreen(),
    );
  }

  static void _rebuildAll(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_rebuildAll);
  }
}
