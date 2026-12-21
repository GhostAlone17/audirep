import 'dart:typed_data';

import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:audi_rep/features/visualizer/styles/highway_notes_styles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final chart = BeatChart.fromRaw([500, 0, 1000, 1000, 3, 500, 5000, 1, 800]);

  test('bandsAt elige el fotograma de ese instante', () {
    final data = Uint8List(64)..fillRange(32, 64, 255);
    final timed = BeatChart(const [], bands: data, frameUs: 20000);
    expect(timed.bandsAt(10)!.first, 0);
    expect(timed.bandsAt(25)!.first, 1);
    expect(timed.bandsAt(9000)!.first, 1);
    expect(chart.bandsAt(10), isNull);
  });

  test('indexAfter encuentra la siguiente nota', () {
    expect(chart.indexAfter(0), 0);
    expect(chart.indexAfter(500), 1);
    expect(chart.indexAfter(9000), 3);
  });

  test('Con canción analizada la nota llega y enciende su botón', () {
    final style = OrbitStyle();
    final data = List<double>.filled(32, 0.2);
    style.advance(data, 1 / 60, false, chart: chart, ms: 100);
    expect(style.views.map((n) => n.lane), [0, 3]);
    expect(style.views.every((n) => n.incoming), isTrue);
    style.advance(data, 1 / 60, false, chart: chart, ms: 510);
    expect(style.flash[0], 1);
    expect(style.views.map((n) => n.lane), [3]);
  });
}
