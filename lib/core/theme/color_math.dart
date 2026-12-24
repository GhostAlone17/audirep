import 'dart:math' as math;

/// Matemática de color sin Flutter, para poder probarla con Dart puro.
/// Los colores van como enteros 0xRRGGBB (sin transparencia).

class Hsv {
  const Hsv(this.h, this.s, this.v);

  /// Tono 0–360, saturación 0–1, brillo 0–1.
  final double h;
  final double s;
  final double v;

  Hsv copyWith({double? h, double? s, double? v}) =>
      Hsv(h ?? this.h, s ?? this.s, v ?? this.v);
}

class Hsl {
  const Hsl(this.h, this.s, this.l);
  final double h;
  final double s;
  final double l;
}

int _pack(double r, double g, double b) =>
    (((r * 255).round().clamp(0, 255)) << 16) |
    (((g * 255).round().clamp(0, 255)) << 8) |
    ((b * 255).round().clamp(0, 255));

int hsvToRgb(double h, double s, double v) {
  final hue = ((h % 360) + 360) % 360;
  final c = v * s;
  final x = c * (1 - ((hue / 60) % 2 - 1).abs());
  final m = v - c;
  final (r, g, b) = switch (hue ~/ 60) {
    0 => (c, x, 0.0),
    1 => (x, c, 0.0),
    2 => (0.0, c, x),
    3 => (0.0, x, c),
    4 => (x, 0.0, c),
    _ => (c, 0.0, x),
  };
  return _pack(r + m, g + m, b + m);
}

Hsv rgbToHsv(int rgb) {
  final r = ((rgb >> 16) & 0xFF) / 255;
  final g = ((rgb >> 8) & 0xFF) / 255;
  final b = (rgb & 0xFF) / 255;
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final d = max - min;
  var h = 0.0;
  if (d != 0) {
    if (max == r) {
      h = 60 * (((g - b) / d) % 6);
    } else if (max == g) {
      h = 60 * ((b - r) / d + 2);
    } else {
      h = 60 * ((r - g) / d + 4);
    }
  }
  if (h < 0) h += 360;
  return Hsv(h, max == 0 ? 0 : d / max, max);
}

int hslToRgb(double h, double s, double l) {
  final c = (1 - (2 * l - 1).abs()) * s;
  // Mismo cálculo que HSV, a partir de brillo y saturación equivalentes.
  final v = l + c / 2;
  final sv = v == 0 ? 0.0 : 2 * (1 - l / v);
  return hsvToRgb(h, sv.clamp(0.0, 1.0), v.clamp(0.0, 1.0));
}

Hsl rgbToHsl(int rgb) {
  final hsv = rgbToHsv(rgb);
  final l = hsv.v * (1 - hsv.s / 2);
  final s = (l == 0 || l == 1) ? 0.0 : (hsv.v - l) / math.min(l, 1 - l);
  return Hsl(hsv.h, s.clamp(0.0, 1.0), l);
}

/// "#E8590C", "e8590c" o "#E50" (abreviado). Null si no es un color válido.
int? parseHex(String text) {
  var t = text.trim();
  if (t.startsWith('#')) t = t.substring(1);
  if (t.length == 3) t = t.split('').map((c) => '$c$c').join();
  if (t.length != 6) return null;
  return int.tryParse(t, radix: 16);
}

String formatHex(int rgb) =>
    '#${(rgb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Colores de un tema derivados de uno solo elegido por el usuario.
class DerivedColors {
  const DerivedColors({
    required this.primary,
    required this.primaryLight,
    required this.accent,
    required this.surface,
    required this.card,
    required this.cardHover,
    required this.nav,
  });

  final int primary;
  final int primaryLight;
  final int accent;
  final int surface;
  final int card;
  final int cardHover;
  final int nav;
}

/// Del color elegido salen el resto de colores del tema, como en las paletas
/// predefinidas: acento claro, acento complementario y fondos oscuros del
/// mismo tono.
///
/// El color principal se acota en luminosidad (muy oscuro desaparece sobre los
/// fondos oscuros y muy claro sobre los claros), para que los textos y
/// controles que lo usan sigan legibles.
DerivedColors deriveColors(int rgb) {
  final base = rgbToHsl(rgb);
  final l = base.l.clamp(0.32, 0.70).toDouble();
  final primary = hslToRgb(base.h, base.s, l);

  final surfaceSat = (base.s * 0.5).clamp(0.06, 0.32).toDouble();
  int dark(double lightness) => hslToRgb(base.h, surfaceSat, lightness);

  return DerivedColors(
    primary: primary,
    primaryLight: hslToRgb(base.h, base.s * 0.9, (l + 0.22).clamp(0.72, 0.86)),
    accent: hslToRgb(
      base.h + 35,
      base.s.clamp(0.55, 1.0).toDouble(),
      0.58,
    ),
    surface: dark(0.13),
    card: dark(0.17),
    cardHover: dark(0.22),
    nav: dark(0.08),
  );
}
