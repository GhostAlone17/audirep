import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Widget raíz de la aplicación.
class AudiRepApp extends ConsumerWidget {
  const AudiRepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El tema se lee desde Riverpod (se puede cambiar en Ajustes)
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Audi Rep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const LibraryScreen(),
    );
  }
}
