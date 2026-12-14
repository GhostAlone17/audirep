import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Todos los preajustes tienen un valor por banda y dentro del rango', () {
    for (final entry in eqPresets.entries) {
      expect(entry.value.length, eqFrequencies.length, reason: entry.key);
      expect(entry.value.every((v) => v.abs() <= eqMaxDb), isTrue,
          reason: entry.key);
    }
  });

  test('Lo guardado se recupera igual', () {
    const state = EqualizerState(
      gains: [1, 2, 3, 4, 5],
      custom: [1, 2, 3, 4, 5],
      isEnabled: false,
      bass: 400,
      surround: 250,
      presetName: eqCustomPreset,
    );
    final restored = EqualizerState.fromJson(state.toJson());

    expect(restored.gains, state.gains);
    expect(restored.isEnabled, isFalse);
    expect(restored.bass, 400);
    expect(restored.surround, 250);
    expect(restored.presetName, eqCustomPreset);
  });

  test('Datos dañados quedan en valores seguros', () {
    final restored = EqualizerState.fromJson({
      'gains': [99, -99, 0, 0, 0],
      'custom': 'roto',
      'bass': 5000,
      'surround': 'x',
    });

    expect(restored.gains, [eqMaxDb, -eqMaxDb, 0, 0, 0]);
    expect(restored.custom, [0, 0, 0, 0, 0]);
    expect(restored.bass, 1000);
    expect(restored.surround, 0);
  });

  test('Una paleta desconocida vuelve al azul', () {
    expect(AppPalette.byId('no-existe').id, 'blue');
    expect(AppPalette.byId(null).id, 'blue');
    expect(AppPalette.byId('violet').name, 'Violeta');
  });

  test('Los identificadores de paleta no se repiten', () {
    final ids = AppPalette.all.map((p) => p.id).toSet();
    expect(ids.length, AppPalette.all.length);
  });
}
