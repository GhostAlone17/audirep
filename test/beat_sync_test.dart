import 'package:audi_rep/domain/entities/beat_analysis.dart';
import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:flutter_test/flutter_test.dart';

/// Almacén en memoria para no tocar la base de datos en los tests.
class _FakeStore implements BeatStore {
  final Map<String, List<int>> rows = {};
  int loadCalls = 0;

  @override
  Future<List<int>?> load(String audioId) async {
    loadCalls++;
    return rows[audioId];
  }

  @override
  Future<void> save(String audioId, List<int> notes) async {
    rows[audioId] = List<int>.from(notes);
  }
}

void main() {
  late _FakeStore store;
  var analyzeCalls = 0;

  setUp(() {
    BeatSync.reset();
    store = _FakeStore();
    BeatSync.store = store;
    analyzeCalls = 0;
    BeatSync.analyzer = (path) async {
      analyzeCalls++;
      // Trío [ms, carril, fuerza] como el analizador real.
      return {'notes': <int>[100, 0, 800, 400, 1, 900]};
    };
  });

  tearDown(BeatSync.reset);

  test('Si la canción ya está guardada no se vuelve a analizar', () async {
    store.rows['a'] = <int>[10, 0, 500];

    await BeatSync.follow('a', '/songs/a.mp3');

    expect(analyzeCalls, 0, reason: 'el análisis guardado es suficiente');
    expect(BeatSync.chart, isNotNull);
    expect(BeatSync.chart!.notes.single.ms, 10);
    expect(BeatSync.status.value, 'Ritmo sincronizado');
    expect(store.loadCalls, 1);
  });

  test('Sin nada guardado se analiza una vez y se guarda', () async {
    await BeatSync.follow('b', '/songs/b.mp3');

    expect(analyzeCalls, 1);
    expect(store.rows['b'], <int>[100, 0, 800, 400, 1, 900]);
    expect(BeatSync.chart, isNotNull);
    expect(BeatSync.status.value, 'Ritmo sincronizado');

    // Las reconstrucciones siguientes no repiten el trabajo.
    await BeatSync.follow('b', '/songs/b.mp3');
    expect(analyzeCalls, 1);
    expect(store.loadCalls, 1);
  });

  test('Si el análisis no da golpes se queda en vivo, sin guardar', () async {
    BeatSync.analyzer = (path) async {
      analyzeCalls++;
      return null; // archivo ilegible o plugin ausente
    };

    await BeatSync.follow('c', '/songs/c.mp3');

    expect(analyzeCalls, 1);
    expect(BeatSync.chart, isNull);
    expect(BeatSync.status.value, 'En vivo');
    expect(store.rows.containsKey('c'), isFalse);

    // Tampoco se reintenta en cada reconstrucción.
    await BeatSync.follow('c', '/songs/c.mp3');
    expect(analyzeCalls, 1);
  });

  test('Al cambiar de canción el resultado de la anterior se conserva', () async {
    await BeatSync.follow('d', '/songs/d.mp3');
    expect(store.rows.containsKey('d'), isTrue);

    await BeatSync.follow('e', '/songs/e.mp3');
    expect(analyzeCalls, 2);
    expect(BeatSync.status.value, 'Ritmo sincronizado');

    // Volver a la primera es instantáneo, sin analizar otra vez.
    await BeatSync.follow('d', '/songs/d.mp3');
    expect(analyzeCalls, 2);
    expect(BeatSync.chart, isNotNull);
  });

  test('Sin ruta de archivo no hay análisis (modo en vivo)', () async {
    await BeatSync.follow('f', '');

    expect(analyzeCalls, 0);
    expect(BeatSync.chart, isNull);
    expect(BeatSync.status.value, 'En vivo');
    expect(store.rows.containsKey('f'), isFalse);
  });

  test('Las claves de medición del analizador no estorban', () async {
    BeatSync.analyzer = (path) async {
      return {
        'notes': <int>[50, 2, 700],
        'msWait': 3,
        'msSetup': 10,
        'msDecode': 100,
        'msFeed': 40,
        'msFinish': 5,
        'msTotal': 158,
        'audioMs': 200000,
        'noteCount': 1,
      };
    };

    await BeatSync.follow('g', '/songs/g.mp3');

    expect(BeatSync.chart, isNotNull);
    expect(BeatSync.chart!.notes.single.ms, 50);
    expect(store.rows['g'], <int>[50, 2, 700]);
    expect(BeatSync.status.value, 'Ritmo sincronizado');
  });

  test('Ajuste «solo en vivo»: sin analizar, sin guardar y sin esperar',
      () async {
    BeatSync.liveOnlyPref = () async => true;

    await BeatSync.follow('h', '/songs/h.mp3');

    expect(analyzeCalls, 0);
    expect(store.loadCalls, 0, reason: 'ni siquiera se mira la base de datos');
    expect(BeatSync.chart, isNull);
    expect(BeatSync.status.value, 'En vivo');

    // Las reconstrucciones siguientes no repiten el aviso.
    await BeatSync.follow('h', '/songs/h.mp3');
    expect(analyzeCalls, 0);
    expect(store.loadCalls, 0);
    expect(BeatSync.status.value, 'En vivo');
  });

  test('Al desactivar «solo en vivo» el análisis vuelve al momento',
      () async {
    BeatSync.liveOnlyPref = () async => true;
    await BeatSync.follow('i', '/songs/i.mp3');
    expect(BeatSync.status.value, 'En vivo');

    // El ajuste se consulta en cada follow: basta con limpiar (como hace la
    // pantalla de ajustes) para que la canción actual se analice.
    BeatSync.liveOnlyPref = () async => false;
    BeatSync.clear();
    await BeatSync.follow('i', '/songs/i.mp3');

    expect(analyzeCalls, 1);
    expect(BeatSync.chart, isNotNull);
    expect(BeatSync.status.value, 'Ritmo sincronizado');
    expect(store.rows.containsKey('i'), isTrue);
  });
}
