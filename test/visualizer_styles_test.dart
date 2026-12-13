import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/particles_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';

void main() {
  test('Todos los estilos tienen nombre', () {
    expect(BarsStyle().name, 'Barras');
    expect(RadialStyle().name, 'Radial');
    expect(ParticlesStyle().name, 'Partículas');
    expect(OscilloscopeStyle().name, 'Osciloscopio');
  });

  test('BarsStyle pinta sin errores', () {
    final style = BarsStyle();
    expect(
      () => style.paint(Canvas(), const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
  });

  test('RadialStyle pinta sin errores', () {
    final style = RadialStyle();
    expect(
      () => style.paint(Canvas(), const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
  });

  test('ParticlesStyle pinta sin errores', () {
    final style = ParticlesStyle();
    expect(
      () => style.paint(Canvas(), const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
  });

  test('OscilloscopeStyle pinta sin errores', () {
    final style = OscilloscopeStyle();
    expect(
      () => style.paint(Canvas(), const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
  });

  test('Todos los estilos toleran datos vacíos', () {
    final styles = [
      BarsStyle(),
      RadialStyle(),
      ParticlesStyle(),
      OscilloscopeStyle(),
    ];
    for (final style in styles) {
      expect(
        () => style.paint(Canvas(), const Size(200, 200), []),
        returnsNormally,
      );
    }
  });
}
