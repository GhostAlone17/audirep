/// Versión del detector que produjo los golpes guardados.
///
/// Si cambia la detección (p. ej. al mejorar la resolución de graves), sube
/// este número y todas las canciones guardadas se reanalizan solas.
const int kBeatAnalysisVersion = 1;

/// Dónde se guardan los golpes ya analizados de cada canción.
///
/// Analizar una canción cuesta decodificar el archivo entero, así que el
/// resultado se guarda una sola vez y a partir de ahí es instantáneo.
abstract class BeatStore {
  /// Trios `[ms, carril, fuerza]` de [audioId], o null si no hay nada
  /// aprovechable (sin analizar, o de otra versión del detector).
  Future<List<int>?> load(String audioId);

  /// Guarda los golpes de [audioId] para no volver a analizarla.
  Future<void> save(String audioId, List<int> notes);
}
