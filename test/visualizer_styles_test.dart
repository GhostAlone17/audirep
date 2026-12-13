import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/particles_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:ui';

void main() {
  test('Todos los estilos tienen nombre', () {
    expect(BarsStyle().name, 'Barras');
    expect(RadialStyle().name, 'Radial');
    expect(ParticlesStyle().name, 'Partículas');
    expect(OscilloscopeStyle().name, 'Osciloscopio');
  });

  test('BarsStyle pinta sin errores', () {
    final style = BarsStyle();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    expect(
      () => style.paint(canvas, const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
    recorder.endRecording();
  });

  test('RadialStyle pinta sin errores', () {
    final style = RadialStyle();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    expect(
      () => style.paint(canvas, const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
    recorder.endRecording();
  });

  test('ParticlesStyle pinta sin errores', () {
    final style = ParticlesStyle();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    expect(
      () => style.paint(canvas, const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
    recorder.endRecording();
  });

  test('OscilloscopeStyle pinta sin errores', () {
    final style = OscilloscopeStyle();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    expect(
      () => style.paint(canvas, const Size(200, 200), [0.1, 0.5, 0.8]),
      returnsNormally,
    );
    recorder.endRecording();
  });

  test('Todos los estilos toleran datos vacíos', () {
    final styles = [
      BarsStyle(),
      RadialStyle(),
      ParticlesStyle(),
      OscilloscopeStyle(),
    ];
    for (final style in styles) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      expect(
        () => style.paint(canvas, const Size(200, 200), []),
        returnsNormally,
      );
      recorder.endRecording();
    }
  });
}
