import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';

void main() {
  test('BarsStyle tiene nombre', () {
    final style = BarsStyle();
    expect(style.name, 'Barras');
  });

  test('BarsStyle pinta sin errores con datos vacíos', () {
    final style = BarsStyle();
    expect(() => style.paint(Canvas(), const Size(200, 200), []), returnsNormally);
  });

  test('BarsStyle pinta con datos', () {
    final style = BarsStyle();
    expect(
      () => style.paint(
        Canvas(),
        const Size(200, 200),
        [0.2, 0.5, 0.8, 1.0],
      ),
      returnsNormally,
    );
  });
}
