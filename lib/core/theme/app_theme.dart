import 'package:flutter/material.dart';

/// Colores de un tema. El texto es el mismo en todos (todos son oscuros).
class AppPalette {
  final String id;
  final String name;
  final Color primary;
  final Color primaryLight;
  final Color accent;
  final Color background;
  final Color surface;
  final Color card;
  final Color cardHover;

  /// Barra de navegación y mini reproductor.
  final Color nav;

  const AppPalette({
    required this.id,
    required this.name,
    required this.primary,
    required this.primaryLight,
    required this.accent,
    this.background = const Color(0xFF0A0A0A),
    required this.surface,
    required this.card,
    required this.cardHover,
    required this.nav,
  });

  static const AppPalette blue = AppPalette(
    id: 'blue',
    name: 'Azul',
    primary: Color(0xFF0984E3),
    primaryLight: Color(0xFF74B9FF),
    accent: Color(0xFF00CEC9),
    surface: Color(0xFF1A1A2E),
    card: Color(0xFF16213E),
    cardHover: Color(0xFF1A2744),
    nav: Color(0xFF0F0F1A),
  );

  static const List<AppPalette> all = [
    blue,
    AppPalette(
      id: 'amoled',
      name: 'Negro',
      primary: Color(0xFF3D8BFF),
      primaryLight: Color(0xFF9CC3FF),
      accent: Color(0xFFB0BEC5),
      background: Color(0xFF000000),
      surface: Color(0xFF0D0D0D),
      card: Color(0xFF141414),
      cardHover: Color(0xFF242424),
      nav: Color(0xFF000000),
    ),
    AppPalette(
      id: 'violet',
      name: 'Violeta',
      primary: Color(0xFF7C5CFF),
      primaryLight: Color(0xFFB7A6FF),
      accent: Color(0xFFFF6BCB),
      surface: Color(0xFF1E1830),
      card: Color(0xFF261E40),
      cardHover: Color(0xFF312750),
      nav: Color(0xFF120E1F),
    ),
    AppPalette(
      id: 'emerald',
      name: 'Esmeralda',
      primary: Color(0xFF0F9D6E),
      primaryLight: Color(0xFF6EE7B7),
      accent: Color(0xFFB8E65C),
      surface: Color(0xFF14241F),
      card: Color(0xFF152E27),
      cardHover: Color(0xFF1D3D34),
      nav: Color(0xFF0C1714),
    ),
    AppPalette(
      id: 'sunset',
      name: 'Atardecer',
      primary: Color(0xFFE8622C),
      primaryLight: Color(0xFFFFA57A),
      accent: Color(0xFFFFC93C),
      surface: Color(0xFF261A18),
      card: Color(0xFF33211E),
      cardHover: Color(0xFF442C27),
      nav: Color(0xFF170F0E),
    ),
    AppPalette(
      id: 'ruby',
      name: 'Rubí',
      primary: Color(0xFFD6335C),
      primaryLight: Color(0xFFFF8FA8),
      accent: Color(0xFFFF9F68),
      surface: Color(0xFF251519),
      card: Color(0xFF331B22),
      cardHover: Color(0xFF43242D),
      nav: Color(0xFF160C0F),
    ),
  ];

  static AppPalette byId(String? id) =>
      all.firstWhere((p) => p.id == id, orElse: () => blue);
}

/// Tema de la aplicación: Material Design 3 oscuro con paleta elegible.
class AppTheme {
  AppTheme._();

  /// Paleta activa. La cambia `paletteProvider`.
  static AppPalette palette = AppPalette.blue;

  static Color get primary => palette.primary;
  static Color get primaryLight => palette.primaryLight;
  static Color get accent => palette.accent;

  static Color get bgDark => palette.background;
  static Color get surfaceDark => palette.surface;
  static Color get cardDark => palette.card;
  static Color get cardDarkHover => palette.cardHover;
  static Color get navDark => palette.nav;

  // Texto
  static const Color textPrimary = Color(0xFFEAEAEA);
  static const Color textSecondary = Color(0xFFB2B2B2);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDark,
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: accent,
        surface: surfaceDark,
        onPrimary: Colors.white,
        onSurface: textPrimary,
        surfaceContainerHighest: cardDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.nav,
        selectedItemColor: primary,
        unselectedItemColor: Color(0xFF636E72),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: Color(0xFF636E72),
        indicatorColor: primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: Color(0xFF636E72)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cardDark,
        contentTextStyle: const TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: surfaceDark,
        thickness: 1,
      ),
    );
  }
}
