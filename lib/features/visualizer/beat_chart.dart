import 'package:audi_rep/core/native/audio_native_bridge.dart';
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

  /// Adelanto para compensar lo que tarda en verse el dibujo. Subirlo si las
  /// ondas van tarde; bajarlo (o negativo, p. ej. Bluetooth) si se adelantan.
  static const int leadMs = 40;

  static int now() => position() + leadMs;

  /// Texto para el encabezado del reproductor.
  static final ValueNotifier<String> status = ValueNotifier('Reproduciendo');

  static final Map<String, BeatChart> _cache = {};
  static final Set<String> _pending = {};
  static String? _current;

  /// Pide el análisis de la canción; mientras llega, [chart] es null y las
  /// ondas siguen en vivo. Se puede llamar en cada reconstrucción.
  static Future<void> follow(String id, String path) async {
    if (_current == id) return;
    _current = id;
    chart = _cache[id];
    // Se llama desde build: el aviso al encabezado va después.
    await null;
    if (_current != id) return;
    if (chart != null) {
      status.value = 'Ritmo sincronizado';
      return;
    }
    status.value = path.isEmpty ? 'En vivo' : 'Analizando ritmo…';
    if (path.isEmpty || !_pending.add(id)) return;
    BeatChart? result;
    try {
      final data = await AudioNativeBridge().analyzeBeats(path);
      final notes = data?['notes'] as List<int>?;
      if (notes != null && notes.isNotEmpty) {
        result = BeatChart.fromRaw(notes,
            bands: data?['bands'] as Uint8List?,
            frameUs: data?['frameUs'] as int? ?? 0);
        _cache[id] = result;
        if (_cache.length > 30) _cache.remove(_cache.keys.first);
      }
    } catch (_) {
      // Sin plugin o archivo ilegible: se queda en vivo.
    } finally {
      _pending.remove(id);
    }
    if (_current != id) return;
    chart = result;
    status.value = result == null ? 'En vivo' : 'Ritmo sincronizado';
  }

  static void clear() {
    _current = null;
    chart = null;
    status.value = 'Reproduciendo';
  }
}
