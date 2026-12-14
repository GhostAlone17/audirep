import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/styles/mirror_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/tunnel_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Los nombres de estilo coinciden con los estilos reales', () {
    final names = [
      BarsStyle().name,
      RadialStyle().name,
      LiquidStyle().name,
      OscilloscopeStyle().name,
      MirrorStyle().name,
      TunnelStyle().name,
    ];
    expect(names, visualizerStyleNames);
  });

  test('Cada estilo tiene icono', () {
    for (final name in visualizerStyleNames) {
      expect(visualizerStyleIcons[name], isNotNull, reason: name);
    }
  });

  test('El radial amplifica lo suave pero con límite', () {
    expect(RadialStyle.gainFor(1.0), 1.0);
    expect(RadialStyle.gainFor(0.5), 2.0);
    expect(RadialStyle.gainFor(0.05), 2.5); // tope: no exagera el silencio
  });
}
