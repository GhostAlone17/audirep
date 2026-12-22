import 'package:audi_rep/features/visualizer/styles/aurora_style.dart';
import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/blocks_style.dart';
import 'package:audi_rep/features/visualizer/styles/fireflies_style.dart';
import 'package:audi_rep/features/visualizer/styles/highway_notes_styles.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/styles/mirror_style.dart';
import 'package:audi_rep/features/visualizer/styles/mountain_style.dart';
import 'package:audi_rep/features/visualizer/styles/pulse_styles.dart';
import 'package:audi_rep/features/visualizer/styles/orb_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:audi_rep/features/visualizer/styles/peak_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/silk_style.dart';
import 'package:audi_rep/features/visualizer/styles/tide_style.dart';
import 'package:audi_rep/features/visualizer/styles/tunnel_style.dart';
import 'package:audi_rep/features/visualizer/styles/vu_cluster_style.dart';
import 'package:audi_rep/features/visualizer/styles/vu_style.dart';
import 'package:audi_rep/features/visualizer/styles/waveform_style.dart';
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
    expect(BlocksStyle().name, 'Bloques retro');
    expect(WaveformStyle().name, 'Onda clásica');
    expect(HorizonStyle().name, 'Horizonte neón');
    expect(PeakStyle().name, 'Picos');
    expect(MountainStyle().name, 'Montaña');
    expect(VuStyle().name, 'VU clásico');
    expect(VuClusterStyle().name, 'Tablero clásico');
    expect(AuroraStyle().name, 'Aurora');
    expect(TideStyle().name, 'Marea');
    expect(FirefliesStyle().name, 'Luciérnagas');
    expect(OrbStyle().name, 'Orbe');
    expect(SilkStyle().name, 'Seda');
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

  test('Los estilos nuevos pintan sin errores', () {
    final styles = <String, dynamic>{
      'Bloques retro': BlocksStyle(),
      'Onda clásica': WaveformStyle(),
      'Horizonte neón': HorizonStyle(),
      'Picos': PeakStyle(),
      'Montaña': MountainStyle(),
      'VU clásico': VuStyle(),
      'Tablero clásico': VuClusterStyle(),
      'Autopista': HighwayStyle(),
      'Mástil neón': NeonFretStyle(),
      'Órbita de notas': OrbitStyle(),
      'Cuerdas': StringsStyle(),
      'Rejilla elástica': GridStyle(),
      'Altavoz': SpeakerStyle(),
      'Hélice': HelixStyle(),
      'Rayos': LightningStyle(),
      'Aurora': AuroraStyle(),
      'Marea': TideStyle(),
      'Luciérnagas': FirefliesStyle(),
      'Orbe': OrbStyle(),
      'Seda': SilkStyle(),
    };
    for (final entry in styles.entries) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      expect(
        () => entry.value.paint(canvas, const Size(200, 200),
            [0.1, 0.5, 0.8, 0.3, 0.9]),
        returnsNormally,
        reason: entry.key,
      );
      recorder.endRecording();
    }
  });

  test('Todos los estilos toleran datos vacíos', () {
    final styles = [
      BarsStyle(),
      RadialStyle(),
      LiquidStyle(),
      OscilloscopeStyle(),
      MirrorStyle(),
      TunnelStyle(),
      BlocksStyle(),
      WaveformStyle(),
      HorizonStyle(),
      PeakStyle(),
      MountainStyle(),
      VuStyle(),
      VuClusterStyle(),
      HighwayStyle(),
      NeonFretStyle(),
      OrbitStyle(),
      StringsStyle(),
      GridStyle(),
      SpeakerStyle(),
      HelixStyle(),
      LightningStyle(),
      AuroraStyle(),
      TideStyle(),
      FirefliesStyle(),
      OrbStyle(),
      SilkStyle(),
    ];
    for (final style in styles) {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      expect(
        () => style.paint(canvas, const Size(200, 200), []),
        returnsNormally,
        reason: style.name,
      );
      recorder.endRecording();
    }
  });

  test('Todos los estilos pintan en la zona de ondas (40 px) y en ancho',
      () {
    // Tamaños reales del reproductor: zona de ondas mínima (40 px de alto),
    // apilada en vertical y en horizontal junto a la carátula.
    const sizes = [
      Size(200, 40), // mínimo vertical
      Size(400, 160), // máximo vertical
      Size(90, 120), // columna estrecha (horizontal)
    ];
    final styles = [
      BarsStyle(),
      RadialStyle(),
      LiquidStyle(),
      OscilloscopeStyle(),
      MirrorStyle(),
      TunnelStyle(),
      BlocksStyle(),
      WaveformStyle(),
      HorizonStyle(),
      PeakStyle(),
      MountainStyle(),
      VuStyle(),
      VuClusterStyle(),
      HighwayStyle(),
      NeonFretStyle(),
      OrbitStyle(),
      StringsStyle(),
      GridStyle(),
      SpeakerStyle(),
      HelixStyle(),
      LightningStyle(),
      AuroraStyle(),
      TideStyle(),
      FirefliesStyle(),
      OrbStyle(),
      SilkStyle(),
    ];
    for (final style in styles) {
      for (final size in sizes) {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder);
        expect(
          () => style.paint(canvas, size, [0.1, 0.5, 0.8, 0.3, 0.9]),
          returnsNormally,
          reason: '${style.name} en $size',
        );
        recorder.endRecording();
      }
    }
  });

  test('Bloques retro cuantiza la altura a cinco escalones', () {
    for (var v = 0.0; v <= 1.0; v += 0.01) {
      final q = BlocksStyle.quantize(v);
      expect(q, inInclusiveRange(0.0, 1.0));
      expect((q * 5).roundToDouble(), closeTo(q * 5, 1e-9),
          reason: 'altura $v → $q no es múltiplo de 1/5');
    }
    expect(BlocksStyle.quantize(0.31), 0.4);
    expect(BlocksStyle.quantize(0.09), 0.0);
  });

  test('El capuchón de Picos nunca sube solo', () {
    expect(PeakStyle.nextPeak(0.8, 0.1, 1.0), closeTo(0.45, 1e-9));
    expect(PeakStyle.nextPeak(0.3, 0.9, 1.0), 0.9); // sube al instante
    expect(PeakStyle.nextPeak(0.5, 0.2, 0.0), 0.5); // sin tiempo no cae
    expect(PeakStyle.nextPeak(0.5, 0.2, 10.0), inInclusiveRange(0.0, 0.2));
  });

  test('La aguja del VU queda dentro de su barrido', () {
    expect(VuStyle.needleT(0), closeTo(0.04, 1e-9));
    expect(VuStyle.needleT(0.5), closeTo(0.5, 1e-9));
    expect(VuStyle.needleT(1), closeTo(0.96, 1e-9));
    expect(VuStyle.needleT(-3), 0.04); // acotado
    expect(VuStyle.needleT(7), closeTo(0.96, 1e-9)); // acotado
  });

  test('La energía de cada zona del líquido está entre 0 y 1', () {
    expect(LiquidStyle.energy([1, 1, 0, 0], 0, 0.5), 1);
    expect(LiquidStyle.energy([1, 1, 0, 0], 0.5, 1), 0);
    expect(LiquidStyle.energy([5], 0, 0.25), 1);
    expect(LiquidStyle.energy([], 0, 1), 0);
  });

  test('Los mástiles crean una nota por golpe y la retiran al salir', () {
    for (final style in [NeonFretStyle(), OrbitStyle()]) {
      final quiet = List<double>.filled(32, 0.2);
      style.advance(quiet, 1 / 60, false);
      expect(style.noteCount, 0, reason: style.name);
      style.advance(quiet, 1 / 60, true);
      expect(style.noteCount, 1, reason: style.name);
      style.advance(quiet, style.life, false);
      expect(style.noteCount, 0, reason: style.name);
    }
  });

  test('En vivo las notas bajan del horizonte a la línea de golpe', () {
    final style = NeonFretStyle();
    final quiet = List<double>.filled(32, 0.2);
    style.advance(quiet, 1 / 60, false);
    style.advance(quiet, 1 / 60, true); // el golpe nace en el horizonte

    final born = style.views.single;
    expect(born.incoming, isTrue, reason: 'igual que con análisis');
    expect(born.q, closeTo(1.0, 1e-9), reason: 'nace en el horizonte');
    expect(born.alpha, 0, reason: 'aparece según desciende');

    style.advance(quiet, style.life / 2, false);
    final mid = style.views.single;
    expect(mid.q, lessThan(born.q), reason: 'desciende hacia el botón');
    expect(mid.q, greaterThan(0.1), reason: 'aún no ha aterrizado');

    style.advance(quiet, style.life, false);
    expect(style.noteCount, 0, reason: 'aterriza y se retira');
  });

  test('En silencio un golpe no crea notas en los mástiles', () {
    final style = NeonFretStyle();
    style.advance(List<double>.filled(32, 0), 1 / 60, true);
    expect(style.noteCount, 0);
  });
}
