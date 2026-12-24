import 'package:audi_rep/core/theme/color_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hex', () {
    test('lee con o sin #, en mayúsculas o minúsculas y abreviado', () {
      expect(parseHex('#E8590C'), 0xE8590C);
      expect(parseHex('e8590c'), 0xE8590C);
      expect(parseHex(' #f00 '), 0xFF0000);
    });

    test('rechaza lo que no es un color', () {
      expect(parseHex(''), isNull);
      expect(parseHex('#12'), isNull);
      expect(parseHex('#GGGGGG'), isNull);
      expect(parseHex('#1234567'), isNull);
    });

    test('formatHex es la inversa y rellena con ceros', () {
      expect(formatHex(0xE8590C), '#E8590C');
      expect(formatHex(0x00000F), '#00000F');
    });
  });

  group('HSV', () {
    test('colores conocidos', () {
      expect(hsvToRgb(0, 1, 1), 0xFF0000);
      expect(hsvToRgb(120, 1, 1), 0x00FF00);
      expect(hsvToRgb(240, 1, 1), 0x0000FF);
      expect(hsvToRgb(0, 0, 1), 0xFFFFFF);
      expect(hsvToRgb(0, 0, 0), 0x000000);
    });

    test('el tono da la vuelta (360 = 0, negativos)', () {
      expect(hsvToRgb(360, 1, 1), 0xFF0000);
      expect(hsvToRgb(-120, 1, 1), 0x0000FF);
    });

    test('ida y vuelta sin pérdida visible', () {
      for (final rgb in [0xE8590C, 0x0984E3, 0x7C5CFF, 0x0F9D6E, 0x123456]) {
        final hsv = rgbToHsv(rgb);
        final back = hsvToRgb(hsv.h, hsv.s, hsv.v);
        for (final shift in [16, 8, 0]) {
          final a = (rgb >> shift) & 0xFF;
          final b = (back >> shift) & 0xFF;
          expect((a - b).abs() <= 1, isTrue);
        }
      }
    });

    test('un gris no tiene saturación', () {
      final hsv = rgbToHsv(0x808080);
      expect(hsv.s, 0.0);
    });
  });

  group('deriveColors', () {
    test('un color muy oscuro se aclara hasta ser legible', () {
      final d = deriveColors(0x000000);
      expect(rgbToHsl(d.primary).l >= 0.31, isTrue);
    });

    test('un color casi blanco se oscurece un poco', () {
      final d = deriveColors(0xFFFFFF);
      expect(rgbToHsl(d.primary).l <= 0.71, isTrue);
    });

    test('un color normal se conserva', () {
      final d = deriveColors(0xE8590C);
      final a = rgbToHsl(0xE8590C);
      final b = rgbToHsl(d.primary);
      expect((a.h - b.h).abs() < 1.5, isTrue);
      expect((a.l - b.l).abs() < 0.02, isTrue);
    });

    test('los fondos son oscuros y siguen el tono elegido', () {
      final d = deriveColors(0x7C5CFF);
      final hue = rgbToHsl(0x7C5CFF).h;
      for (final bg in [d.surface, d.card, d.cardHover, d.nav]) {
        final hsl = rgbToHsl(bg);
        expect(hsl.l < 0.25, isTrue);
        expect((hsl.h - hue).abs() < 6, isTrue);
      }
      expect(rgbToHsl(d.nav).l < rgbToHsl(d.surface).l, isTrue);
    });

    test('el acento claro es más claro que el principal', () {
      final d = deriveColors(0x0984E3);
      expect(rgbToHsl(d.primaryLight).l > rgbToHsl(d.primary).l, isTrue);
    });
  });
}
