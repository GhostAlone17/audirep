import 'dart:io';
import 'dart:typed_data';

import 'package:audi_rep/data/local/app_database.dart';
import 'package:audi_rep/domain/entities/beat_analysis.dart';
import 'package:drift/drift.dart';

/// Guarda los golpes analizados en la base de datos de la app.
///
/// Van como enteros de 32 bits comprimidos con gzip: una canción de cuatro
/// minutos ocupa unos pocos KB, así que guardar toda la biblioteca queda en
/// unos pocos MB y solo de las canciones que de verdad se han reproducido.
class DriftBeatStore implements BeatStore {
  DriftBeatStore(this._db);

  final AppDatabase _db;

  @override
  Future<List<int>?> load(String audioId) async {
    final query = _db.select(_db.beatAnalyses)
      ..where((t) => t.audioId.equals(audioId));
    final row = await query.getSingleOrNull();
    // De otra versión del detector: no sirve, hay que analizar otra vez.
    if (row == null || row.version != kBeatAnalysisVersion) return null;
    try {
      final notes = _decode(row.notes);
      return notes.isEmpty ? null : notes;
    } catch (_) {
      return null; // fichero corrupto: se vuelve a analizar
    }
  }

  @override
  Future<void> save(String audioId, List<int> notes) async {
    if (notes.isEmpty) return;
    await _db.into(_db.beatAnalyses).insertOnConflictUpdate(
          BeatAnalysesCompanion.insert(
            audioId: audioId,
            notes: _encode(notes),
            version: const Value(kBeatAnalysisVersion),
          ),
        );
  }

  /// `[ms, carril, fuerza, ...]` → bytes de 32 bits, listos para comprimir.
  static Uint8List _encode(List<int> notes) {
    final data = ByteData(notes.length * 4);
    for (var i = 0; i < notes.length; i++) {
      data.setInt32(i * 4, notes[i], Endian.little);
    }
    return Uint8List.fromList(gzip.encode(data.buffer.asUint8List()));
  }

  static List<int> _decode(Uint8List bytes) {
    final data = ByteData.sublistView(Uint8List.fromList(gzip.decode(bytes)));
    final count = data.lengthInBytes ~/ 4;
    final notes = Int32List(count);
    for (var i = 0; i < count; i++) {
      notes[i] = data.getInt32(i * 4, Endian.little);
    }
    return notes;
  }
}
