import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/mirror_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:audi_rep/features/visualizer/styles/tunnel_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:ui';

void main() {
  test('Todos los estilos tienen nombre', () {
    expect(BarsStyle().name, 'Barras');
    expect(RadialStyle().name, 'Radial');
    expect(LiquidStyle().name, 'Líquido');
    expect(OscilloscopeStyle().name, 'Osciloscopio');
    expect(MirrorStyle().name, 'Espejo neón');
    expect(TunnelStyle().name, 'Túnel de pulsos');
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

  test('LiquidStyle pinta sin errores', () {
    final style = LiquidStyle();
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
      LiquidStyle(),
      OscilloscopeStyle(),
      MirrorStyle(),
      TunnelStyle(),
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

  test('La energía de cada zona del líquido está entre 0 y 1', () {
    expect(LiquidStyle.energy([1, 1, 0, 0], 0, 0.5), 1);
    expect(LiquidStyle.energy([1, 1, 0, 0], 0.5, 1), 0);
    expect(LiquidStyle.energy([5], 0, 0.25), 1);
    expect(LiquidStyle.energy([], 0, 1), 0);
  });
}
