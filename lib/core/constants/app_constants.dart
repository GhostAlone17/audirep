/// Constantes globales de la aplicación.
class AppConstants {
  AppConstants._();

  /// Nombre de la app.
  static const String appName = 'Audi Rep';

  /// Nombre de la base de datos local (Drift/SQLite).
  static const String databaseName = 'audi_rep.db';

  /// Número de bandas FFT enviadas desde el lado nativo al visualizador.
  static const int visualizerBandCount = 32;

  /// Intervalo objetivo de actualización del visualizador (ms).
  static const int visualizerIntervalMs = 33; // ~30 fps

  /// Tamaño de miniatura en listas (px).
  static const int thumbnailListSize = 150;

  /// Tamaño de miniatura en reproductor/visualizador (px).
  static const int thumbnailPlayerSize = 400;

  /// Rutas de carpetas ignoradas por defecto en el escaneo.
  static final List<String> defaultIgnoredFolders = [
    'Android',
    'WhatsApp',
    'Telegram',
    'DCIM',
  ];
}
