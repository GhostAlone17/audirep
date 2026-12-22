import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/domain/entities/beat_analysis.dart';
import 'package:flutter/foundation.dart';

class BeatNote {
  const BeatNote(this.ms, this.lane, this.strength);
  final int ms, lane;
  final double strength;
}

/// Golpes de una canción, ordenados por tiempo.
class BeatChart {
  const BeatChart(this.notes, {this.bands, this.frameUs = 0});

  factory BeatChart.fromRaw(List<int> raw,
          {Uint8List? bands, int frameUs = 0}) =>
      BeatChart([
        for (var i = 0; i + 2 < raw.length; i += 3)
          BeatNote(raw[i], raw[i + 1], raw[i + 2] / 1000),
      ], bands: bands, frameUs: frameUs);

  final List<BeatNote> notes;
  final Uint8List? bands;
  final int frameUs;

  /// Las 32 bandas que suenan en [ms], o null si no hay espectro.
  List<double>? bandsAt(int ms) {
    final data = bands;
    if (data == null || frameUs <= 0 || data.length < 32) return null;
    final frame = (ms * 1000 ~/ frameUs).clamp(0, data.length ~/ 32 - 1);
    return List<double>.generate(32, (i) => data[frame * 32 + i] / 255);
  }

  /// Índice de la primera nota posterior a [ms].
  int indexAfter(int ms) {
    var low = 0, high = notes.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (notes[mid].ms <= ms) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }
}

/// Análisis de la canción actual y su posición de reproducción.
class BeatSync {
  BeatSync._();

  static BeatChart? chart;
  static int Function() position = () => 0;

  /// Preferencia que indica que el usuario abre el visualizador. Mientras no
  /// exista, el reproductor no precalienta el análisis de ritmo (analizar
  /// cuesta decodificar el archivo entero).
  static const String usedPrefKey = 'visualizer.used';

  /// Preferencia A/B «solo en vivo»: mientras esté activa no se analiza nada
  /// (sin «Analizando…», sin guardar) y los golpes los detecta la captura en
  /// tiempo real, como la mayoría de visuales. Para comparar con el análisis.
  static const String liveOnlyPrefKey = 'visualizer.liveOnly';

  /// Consulta de [liveOnlyPrefKey]. Se inyecta desde la app; sin ella
  /// (tests) el análisis sigue funcionando igual.
  static Future<bool> Function()? liveOnlyPref;

  /// true si el modo «solo en vivo» está activo.
  static Future<bool> isLiveOnly() async =>
      liveOnlyPref != null && await liveOnlyPref!();

  /// Golpes guardados en disco. Se inyecta desde la app; si es null se queda
  /// todo en memoria, como al principio.
  static BeatStore? store;

  /// Analizador inyectable (los tests no tienen el plugin nativo).
  static Future<Map<String, dynamic>?> Function(String path)? analyzer;

  /// Adelanto para compensar lo que tarda en verse el dibujo. Subirlo si las
  /// ondas van tarde; bajarlo (o negativo, p. ej. Bluetooth) si se adelantan.
  static const int leadMs = 40;

  static int now() => position() + leadMs;

  /// Texto para el encabezado del reproductor.
  static final ValueNotifier<String> status = ValueNotifier('Reproduciendo');

  static final Map<String, BeatChart> _cache = {};
  static final Set<String> _pending = {};

  /// Canciones cuyo análisis no va a venir (sin ruta, sin plugin o archivo
  /// ilegible): evita que cada reconstrucción lo vuelva a intentar.
  static final Set<String> _givenUp = {};
  static String? _current;

  /// Pide el análisis de la canción; mientras llega, [chart] es null y las
  /// ondas siguen en vivo. Se puede llamar en cada reconstrucción.
  static Future<void> follow(String id, String path) async {
    // Si ya está hecho, en marcha o abandonado, las reconstrucciones no
    // repiten el trabajo.
    if (_current == id &&
        (chart != null || _pending.contains(id) || _givenUp.contains(id))) {
      return;
    }
    _current = id;
    _givenUp.remove(id);
    // Ajuste A/B «solo en vivo»: sin análisis, sin guardar y sin esperar.
    // Se consulta aquí (y no al arrancar) para que el cambio surta efecto en
    // la siguiente reconstrucción, sin reiniciar la app.
    if (await isLiveOnly()) {
      if (_current != id) return; // cambió la canción durante la consulta
      chart = null;
      status.value = 'En vivo';
      _givenUp.add(id); // las reconstrucciones no repiten el aviso
      return;
    }
    chart = _cache[id];
    // Se llama desde build: el aviso al encabezado va después.
    await null;
    if (_current != id) return;
    if (chart != null) {
      status.value = 'Ritmo sincronizado';
      return;
    }
    status.value = path.isEmpty ? 'En vivo' : 'Analizando ritmo…';
    // Ya se analizó en otra sesión: al instante y sin tocar el archivo.
    final saved = await store?.load(id);
    if (_current != id) return;
    if (saved != null) {
      debugPrint('BeatTiming store=hit (golpes ya guardados, sin análisis)'
          ' song=$path');
      // Solo se guardan los golpes (unos KB): el espectro lo pinta la
      // captura en vivo, así que el chart va sin bandas.
      _remember(id, BeatChart.fromRaw(saved));
      chart = _cache[id];
      status.value = 'Ritmo sincronizado';
      return;
    }
    if (path.isEmpty) {
      _givenUp.add(id);
      return;
    }
    if (!_pending.add(id)) return;
    BeatChart? result;
    List<int>? notes;
    try {
      final watch = Stopwatch()..start();
      final data = await (analyzer ?? AudioNativeBridge().analyzeBeats)(path);
      watch.stop();
      // Una línea por análisis con el desglose del tiempo. Va también en
      // release: es la medición que se lee con `adb logcat -s flutter`
      // (solo aparece con el analizador real, que lleva msTotal).
      if (data != null && data.containsKey('msTotal')) {
        debugPrint(
            'BeatTiming wall=${watch.elapsedMilliseconds}ms '
            'wait=${data['msWait']} setup=${data['msSetup']} '
            'decode=${data['msDecode']} feed=${data['msFeed']} '
            'finish=${data['msFinish']} total=${data['msTotal']} '
            'audio=${data['audioMs']} notes=${data['noteCount']} song=$path');
      }
      final raw = data?['notes'] as List<int>?;
      if (raw != null && raw.isNotEmpty) {
        notes = raw;
        _remember(id, BeatChart.fromRaw(raw));
        result = _cache[id];
      }
    } catch (_) {
      // Sin plugin o archivo ilegible: se queda en vivo.
    } finally {
      _pending.remove(id);
    }
    // Se guarda aunque ya no sea la canción actual: así no se repite nunca.
    if (notes != null) {
      final saveWatch = Stopwatch()..start();
      await store?.save(id, notes);
      saveWatch.stop();
      debugPrint('BeatTiming store=save ${saveWatch.elapsedMilliseconds}ms '
          '(${notes.length ~/ 3} golpes) song=$path');
    }
    if (_current != id) return;
    chart = result;
    status.value = result == null ? 'En vivo' : 'Ritmo sincronizado';
    // Sin resultado no se reintenta en cada reconstrucción (se intentará
    // otra vez cuando cambie la canción).
    if (result == null) _givenUp.add(id);
  }

  /// Guarda en memoria la canción analizada, descartando la más antigua.
  static void _remember(String id, BeatChart value) {
    _cache[id] = value;
    if (_cache.length > 30) _cache.remove(_cache.keys.first);
  }

  /// Deja todo como al arrancar (para tests).
  @visibleForTesting
  static void reset() {
    _current = null;
    _cache.clear();
    _pending.clear();
    _givenUp.clear();
    chart = null;
    store = null;
    analyzer = null;
    liveOnlyPref = null;
    status.value = 'Reproduciendo';
  }

  static void clear() {
    _current = null;
    chart = null;
    status.value = 'Reproduciendo';
  }
}
