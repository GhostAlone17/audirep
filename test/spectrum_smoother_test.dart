import 'package:audi_rep/features/visualizer/spectrum_smoother.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sube rápido hacia la captura', () {
    final s = SpectrumSmoother(2)..setTarget([1, 0.5]);
    for (var i = 0; i < 6; i++) {
      s.tick(1 / 60); // 100 ms
    }
    expect(s.values[0], greaterThan(0.9));
    expect(s.values[1], greaterThan(0.45));
  });

  test('en reposo llega a cero y deja de animar', () {
    final s = SpectrumSmoother(2)
      ..setTarget([1, 1])
      ..tick(1)
      ..rest();
    var frames = 0;
    while (s.tick(1 / 60) && frames < 600) {
      frames++;
    }
    expect(s.values, [0, 0]);
    expect(frames, inInclusiveRange(5, 90));
  });
}
