import 'package:audi_rep/core/native/audio_native_bridge.dart';

class BeatNote {
  const BeatNote(this.ms, this.lane, this.strength);
  final int ms, lane;
  final double strength;
}

/// Golpes de una canción, ordenados por tiempo.
class BeatChart {
  const BeatChart(this.notes);

  factory BeatChart.fromRaw(List<int> raw) => BeatChart([
        for (var i = 0; i + 2 < raw.length; i += 3)
          BeatNote(raw[i], raw[i + 1], raw[i + 2] / 1000),
      ]);

  final List<BeatNote> notes;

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

  static final Map<String, BeatChart> _cache = {};
  static final Set<String> _pending = {};
  static String? _current;

  /// Pide el análisis de la canción; mientras llega, [chart] es null y las
  /// ondas siguen en vivo. Se puede llamar en cada reconstrucción.
  static Future<void> follow(String id, String path) async {
    if (_current == id) return;
    _current = id;
    chart = _cache[id];
    if (chart != null || path.isEmpty || !_pending.add(id)) return;
    try {
      final raw = await AudioNativeBridge().analyzeBeats(path);
      if (raw == null || raw.isEmpty) return;
      final result = BeatChart.fromRaw(raw);
      _cache[id] = result;
      if (_cache.length > 30) _cache.remove(_cache.keys.first);
      if (_current == id) chart = result;
    } catch (_) {
      // Sin plugin o archivo ilegible: se queda en vivo.
    } finally {
      _pending.remove(id);
    }
  }

  static void clear() {
    _current = null;
    chart = null;
  }
}
