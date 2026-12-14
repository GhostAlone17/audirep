import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Seguir sistema toma el brillo del teléfono', () {
    expect(
      AppTheme.resolve(ThemeMode.system, Brightness.light),
      Brightness.light,
    );
    expect(
      AppTheme.resolve(ThemeMode.system, Brightness.dark),
      Brightness.dark,
    );
  });

  test('Modo claro y modo oscuro ignoran el brillo del sistema', () {
    expect(AppTheme.resolve(ThemeMode.light, Brightness.dark),
        Brightness.light);
    expect(AppTheme.resolve(ThemeMode.dark, Brightness.light),
        Brightness.dark);
  });

  test('El texto cambia de claro a oscuro según el modo', () {
    final original = AppTheme.brightness;
    addTearDown(() => AppTheme.brightness = original);

    AppTheme.brightness = Brightness.dark;
    final onDark = AppTheme.textPrimary;
    final secondaryOnDark = AppTheme.textSecondary;

    AppTheme.brightness = Brightness.light;
    expect(AppTheme.textPrimary, isNot(onDark));
    expect(AppTheme.textSecondary, isNot(secondaryOnDark));

    // En claro el texto debe ser oscuro (mejor contraste sobre papel claro).
    expect(
      AppTheme.textPrimary.computeLuminance() <
          onDark.computeLuminance(),
      isTrue,
    );
  });

  test('Las superficies claras y oscuras no son el mismo color', () {
    final original = AppTheme.brightness;
    addTearDown(() => AppTheme.brightness = original);

    AppTheme.brightness = Brightness.dark;
    final darkBg = AppTheme.bgDark;
    final darkCard = AppTheme.cardDark;

    AppTheme.brightness = Brightness.light;
    expect(AppTheme.bgDark, isNot(darkBg));
    expect(AppTheme.cardDark, isNot(darkCard));

    // En oscuro el fondo es más oscuro que la tarjeta; en claro la tarjeta
    // (blanca) es más clara que el papel de fondo.
    expect(darkBg.computeLuminance() < darkCard.computeLuminance(), isTrue);
    expect(
      AppTheme.cardDark.computeLuminance() > AppTheme.bgDark.computeLuminance(),
      isTrue,
    );
  });

  test('La paleta elegida manda en los dos modos (primary/accent)', () {
    final originalPalette = AppTheme.palette;
    final originalBrightness = AppTheme.brightness;
    addTearDown(() {
      AppTheme.palette = originalPalette;
      AppTheme.brightness = originalBrightness;
    });

    AppTheme.palette = AppPalette.byId('violet');
    AppTheme.brightness = Brightness.dark;
    final violetOnDark = AppTheme.primary;

    AppTheme.brightness = Brightness.light;
    expect(AppTheme.primary, violetOnDark);
    expect(AppTheme.accent, AppPalette.byId('violet').accent);
  });

  test('Los ids de paleta no se repiten', () {
    final ids = [for (final p in AppPalette.all) p.id];
    expect(ids.toSet().length, ids.length);
  });

  test('Una paleta desconocida vuelve al azul (nunca lanza)', () {
    expect(AppPalette.byId('no-existe').id, AppPalette.blue.id);
    expect(AppPalette.byId(null).id, AppPalette.blue.id);
  });
}
