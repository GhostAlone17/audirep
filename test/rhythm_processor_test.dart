import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/features/visualizer/rhythm_processor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pruebas del detector de ritmo (R5 del análisis del parche: código
/// crítico sin cubrir).
///
/// Ojo: `RhythmProcessor.beats` es estático y compartido, así que todos los
/// contadores se comprueban por DELTA respecto al valor al empezar cada
/// test, y los tests que lo mutan lo restauran al salir.
void main() {
  test('Una captura vacía sale vacía', () {
    final r = RhythmProcessor();
    expect(r.process(const []), isEmpty);
  });

  test('Conserva la longitud y acota entre 0 y 1', () {
    final r = RhythmProcessor();
    final out = r.process(const [0.5, 2.0, -1.0, 0.25]);
    expect(out, hasLength(4));
    for (final v in out) {
      expect(v, inInclusiveRange(0.0, 1.0));
    }
  });

  test('En silencio no amplifica el ruido (puerta)', () {
    final r = RhythmProcessor();
    // Varias capturas seguidas para asentar suelo/techo y probar la puerta
    // con el rango ya establecido.
    for (var i = 0; i < 6; i++) {
      expect(r.process(List.filled(8, 0.0)), everyElement(0.0));
    }
  });

  test('Estira el rango de las bandas que se mueven', () {
    final r = RhythmProcessor();
    // Asentar suelo/techo con las bandas quietas por abajo.
    for (var i = 0; i < 6; i++) {
      r.process(List.filled(4, 0.05));
    }
    final out = r.process(List.filled(4, 0.4));
    // Sin procesar valdría 0.4; con el rango estirado sale por encima.
    expect(out.first, greaterThan(0.4));
    expect(out.first, inInclusiveRange(0.0, 1.0));
  });

  test('Detecta un golpe por el salto de energía y suma beats', () {
    final r = RhythmProcessor();
    final before = RhythmProcessor.beats;
    // Cuadros planos: sin incremento de energía, sin golpe.
    for (var i = 0; i < 4; i++) {
      r.process(List.filled(8, 0.1));
    }
    expect(RhythmProcessor.beats, before);
    // Salto de golpe a golpe: lo detecta.
    r.process(List.filled(8, 0.9));
    expect(RhythmProcessor.beats, before + 1);
    // Cortafuegos de 4 frames: un segundo salto inmediato no cuenta.
    r.process(List.filled(8, 0.1));
    r.process(List.filled(8, 0.9));
    expect(RhythmProcessor.beats, before + 1);
  });

  test('syncBeats evita el golpe fantasma al activar un estilo', () {
    final saved = RhythmProcessor.beats;
    try {
      final p = Pulse();
      // El contador avanza mientras el estilo no estaba en pantalla.
      RhythmProcessor.beats = saved + 3;
      p.syncBeats();
      p.update(List.filled(8, 0.5));
      expect(p.beat, isFalse, reason: 'sin sincronizar habría dado golpe');
      expect(p.kick, 0);

      // Un golpe real posterior sí se nota.
      RhythmProcessor.beats++;
      p.update(List.filled(8, 0.7));
      expect(p.beat, isTrue);
      expect(p.kick, 1);
    } finally {
      RhythmProcessor.beats = saved;
    }
  });

  test('Sin sincronizar, el primer frame daría un golpe fantasma', () {
    final saved = RhythmProcessor.beats;
    try {
      final p = Pulse();
      RhythmProcessor.beats = saved + 5;
      p.update(List.filled(8, 0.5));
      expect(p.beat, isTrue, reason: 'documenta por qué hace falta syncBeats');
    } finally {
      RhythmProcessor.beats = saved;
    }
  });
}
