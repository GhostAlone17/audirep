import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Widget raíz de la aplicación.
class AudiRepApp extends ConsumerWidget {
  const AudiRepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La interfaz usa colores oscuros fijos (AppTheme.*Dark). Hasta migrar las
    // pantallas a Theme.of(context).colorScheme, la app es solo oscura.
    return MaterialApp(
      title: 'Audi Rep',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const LibraryScreen(),
    );
  }
}
