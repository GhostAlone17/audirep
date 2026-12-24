import 'package:audi_rep/core/theme/color_math.dart';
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

  // Versiones claras de las superficies. Los tonos de acento (primary, accent)
  // se ven bien sobre blanco y sobre negro, así que no se duplican: solo cambia
  // el "papel" sobre el que se pintan.
  final Color lightBackground;
  final Color lightSurface;
  final Color lightCard;
  final Color lightCardHover;
  final Color lightNav;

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
    this.lightBackground = const Color(0xFFF5F6F8),
    this.lightSurface = const Color(0xFFEBEDF1),
    this.lightCard = const Color(0xFFFFFFFF),
    this.lightCardHover = const Color(0xFFE2E5EB),
    this.lightNav = const Color(0xFFFFFFFF),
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
      // Monocromo: antes tenía el primario en azul (0xFF3D8BFF) y la rueda
      // "Negro" se veía azul. Ahora es gris neutro, que va con el fondo puro
      // negro y sigue permitiendo texto blanco encima.
      primary: Color(0xFF757575),
      primaryLight: Color(0xFFBDBDBD),
      accent: Color(0xFF9E9E9E),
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
    // ── Paletas nuevas ──
    // Primarios lo bastante oscuros para llevar texto blanco encima
    // (contraste >= ~3.5:1), así no hace falta un color de texto por paleta.
    AppPalette(
      id: 'amber',
      name: 'Ámbar',
      primary: Color(0xFFB45309),
      primaryLight: Color(0xFFFCD34D),
      accent: Color(0xFFF59E0B),
      surface: Color(0xFF241A0C),
      card: Color(0xFF31240F),
      cardHover: Color(0xFF413015),
      nav: Color(0xFF150E06),
    ),
    AppPalette(
      id: 'turquoise',
      name: 'Turquesa',
      primary: Color(0xFF0891B2),
      primaryLight: Color(0xFF67E8F9),
      accent: Color(0xFF22D3EE),
      surface: Color(0xFF0C1E24),
      card: Color(0xFF10262E),
      cardHover: Color(0xFF16323D),
      nav: Color(0xFF071418),
    ),
    AppPalette(
      id: 'fuchsia',
      name: 'Fucsia',
      primary: Color(0xFFC026D3),
      primaryLight: Color(0xFFF0ABFC),
      accent: Color(0xFFD946EF),
      surface: Color(0xFF22102A),
      card: Color(0xFF2E1536),
      cardHover: Color(0xFF3D1C47),
      nav: Color(0xFF140A19),
    ),
    AppPalette(
      id: 'lime',
      name: 'Lima',
      primary: Color(0xFF4D7C0F),
      primaryLight: Color(0xFFBEF264),
      accent: Color(0xFF84CC16),
      surface: Color(0xFF181F0C),
      card: Color(0xFF212A10),
      cardHover: Color(0xFF2C3816),
      nav: Color(0xFF0F1407),
    ),
    AppPalette(
      id: 'indigo',
      name: 'Índigo',
      primary: Color(0xFF4F46E5),
      primaryLight: Color(0xFFA5B4FC),
      accent: Color(0xFF818CF8),
      surface: Color(0xFF161631),
      card: Color(0xFF1D1D40),
      cardHover: Color(0xFF272753),
      nav: Color(0xFF0C0C1D),
    ),
    AppPalette(
      id: 'pink',
      name: 'Rosa',
      primary: Color(0xFFDB2777),
      primaryLight: Color(0xFFF9A8D4),
      accent: Color(0xFFF472B6),
      surface: Color(0xFF24101B),
      card: Color(0xFF311524),
      cardHover: Color(0xFF411C30),
      nav: Color(0xFF150A11),
    ),
  ];

  /// Prefijo del id de una paleta hecha por el usuario: `custom:E8590C`.
  static const String customPrefix = 'custom:';

  /// Color por defecto del selector personalizado.
  static const int defaultCustomRgb = 0xE8590C;

  /// Paleta hecha a partir de un solo color; el resto sale de él (ver
  /// [deriveColors]).
  factory AppPalette.custom(int rgb) {
    final d = deriveColors(rgb);
    Color c(int v) => Color(0xFF000000 | v);
    return AppPalette(
      id: '$customPrefix${formatHex(rgb).substring(1)}',
      name: 'Personalizado',
      primary: c(d.primary),
      primaryLight: c(d.primaryLight),
      accent: c(d.accent),
      surface: c(d.surface),
      card: c(d.card),
      cardHover: c(d.cardHover),
      nav: c(d.nav),
    );
  }

  bool get isCustom => id.startsWith(customPrefix);

  /// Color elegido por el usuario (solo si [isCustom]).
  int get customRgb =>
      parseHex(id.substring(customPrefix.length)) ?? defaultCustomRgb;

  static AppPalette byId(String? id) {
    if (id != null && id.startsWith(customPrefix)) {
      final rgb = parseHex(id.substring(customPrefix.length));
      if (rgb != null) return AppPalette.custom(rgb);
    }
    return all.firstWhere((p) => p.id == id, orElse: () => blue);
  }
}

/// Tema de la aplicación: Material Design 3 con paleta elegible y modo
/// claro/oscuro.
///
/// Las pantallas leen `AppTheme.*` en lugar de `Theme.of(context)`, así que
/// el brillo efectivo vive en [AppTheme.brightness]: lo fija `main()` antes de
/// pintar y `themeModeProvider` cada vez que cambia la opción del usuario o
/// la del sistema.
class AppTheme {
  AppTheme._();

  /// Paleta activa. La cambia `paletteProvider`.
  static AppPalette palette = AppPalette.blue;

  /// Brillo efectivo del tema (claro u oscuro).
  static Brightness brightness = Brightness.dark;

  static bool get isLight => brightness == Brightness.light;

  /// Brillo que corresponde según la opción elegida y el del sistema.
  static Brightness resolve(ThemeMode mode, Brightness platformBrightness) {
    return switch (mode) {
      ThemeMode.system => platformBrightness,
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
    };
  }

  static Color get primary => palette.primary;
  static Color get primaryLight => palette.primaryLight;
  static Color get accent => palette.accent;

  static Color get bgDark => _bg(isLight);
  static Color get surfaceDark => _surface(isLight);
  static Color get cardDark => _card(isLight);
  static Color get cardDarkHover => _cardHover(isLight);
  static Color get navDark => _nav(isLight);

  static Color _bg(bool light) =>
      light ? palette.lightBackground : palette.background;
  static Color _surface(bool light) =>
      light ? palette.lightSurface : palette.surface;
  static Color _card(bool light) => light ? palette.lightCard : palette.card;
  static Color _cardHover(bool light) =>
      light ? palette.lightCardHover : palette.cardHover;
  static Color _nav(bool light) => light ? palette.lightNav : palette.nav;

  // Texto: en oscuro es claro y en claro es oscuro (mismo gris para los dos
  // modos en los secundarios, para que conserve el contraste relativo).
  static Color get textPrimary => _textPrimary(isLight);
  static Color get textSecondary => _textSecondary(isLight);

  static Color _textPrimary(bool light) =>
      light ? const Color(0xFF14161B) : const Color(0xFFEAEAEA);
  static Color _textSecondary(bool light) =>
      light ? const Color(0xFF545A64) : const Color(0xFFB2B2B2);

  /// Tema Material oscuro (el que se usaba hasta la tanda 7).
  static ThemeData get darkTheme => _build(Brightness.dark);

  /// Tema Material claro.
  static ThemeData get lightTheme => _build(Brightness.light);

  static ThemeData _build(Brightness br) {
    final light = br == Brightness.light;
    final bg = _bg(light);
    final surface = _surface(light);
    final card = _card(light);
    final nav = _nav(light);
    final textPrimary = _textPrimary(light);

    return ThemeData(
      useMaterial3: true,
      brightness: br,
      scaffoldBackgroundColor: bg,
      colorScheme: (light ? ColorScheme.light : ColorScheme.dark)(
        primary: palette.primary,
        secondary: palette.accent,
        surface: surface,
        onPrimary: Colors.white,
        onSurface: textPrimary,
        surfaceContainerHighest: card,
      ),
      appBarTheme: AppBarTheme(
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
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: nav,
        selectedItemColor: palette.primary,
        unselectedItemColor: const Color(0xFF636E72),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.primary,
        unselectedLabelColor: const Color(0xFF636E72),
        indicatorColor: palette.primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: Color(0xFF636E72)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: card,
        contentTextStyle: TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: surface,
        thickness: 1,
      ),
    );
  }
}
