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
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Los nombres de estilo coinciden con los estilos reales', () {
    final names = [
      BarsStyle().name,
      MirrorStyle().name,
      BlocksStyle().name,
      PeakStyle().name,
      WaveformStyle().name,
      OscilloscopeStyle().name,
      LiquidStyle().name,
      MountainStyle().name,
      StringsStyle().name,
      LightningStyle().name,
      RadialStyle().name,
      TunnelStyle().name,
      SpeakerStyle().name,
      GridStyle().name,
      HelixStyle().name,
      HorizonStyle().name,
      HighwayStyle().name,
      NeonFretStyle().name,
      OrbitStyle().name,
      VuStyle().name,
      VuClusterStyle().name,
      AuroraStyle().name,
      TideStyle().name,
      FirefliesStyle().name,
      OrbStyle().name,
      SilkStyle().name,
    ];
    expect(names, visualizerStyleNames);
  });

  test('Cada estilo tiene icono', () {
    for (final name in visualizerStyleNames) {
      expect(visualizerStyleIcons[name], isNotNull, reason: name);
    }
  });

  test('Los grupos cubren exactamente la lista de estilos', () {
    final all = [
      for (final group in visualizerStyleGroups.values) ...group,
    ];
    expect(all.toSet().length, all.length, reason: 'estilos duplicados');
    expect(all, visualizerStyleNames, reason: 'mismo orden que la lista');
  });

  test('El radial amplifica lo suave pero con límite', () {
    expect(RadialStyle.gainFor(1.0), 1.0);
    expect(RadialStyle.gainFor(0.5), 2.0);
    expect(RadialStyle.gainFor(0.05), 2.5); // tope: no exagera el silencio
  });
}
