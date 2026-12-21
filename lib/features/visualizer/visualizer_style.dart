import 'dart:ui';

/// Interfaz común para cada estilo de onda del visualizador.
///
/// Un estilo = una clase. Para añadir un diseño nuevo:
/// 1. Crear una clase que implemente `VisualizerStyle`.
/// 2. Implementar [paint].
/// 3. Registrarla en el selector de estilos.
abstract class VisualizerStyle {
  /// Nombre legible del estilo (se muestra en el selector).
  String get name;

  /// true mientras quede movimiento propio por terminar (en pausa).
  bool get isAnimating => false;

  /// true si el estilo quiere el dato ya procesado por `RhythmProcessor`
  /// (rango estirado + impulso de golpe). Los demás reciben el dato crudo
  /// del FFT, idéntico al de siempre.
  bool get enhancedRhythm => false;

  /// Se llama al montar el estilo en pantalla (y al cambiar a él): el estilo
  /// sincroniza aquí su estado para no arrancar con un golpe fantasma.
  void onActivated() {}

  /// Dibuja el estilo en el canvas.
  ///
  /// [data] contiene 32-64 valores normalizados (0.0 - 1.0) provenientes del FFT.
  void paint(Canvas canvas, Size size, List<double> data);
}

/// Datos normalizados del visualizador (enviados desde Kotlin vía EventChannel).
class VisualizerData {
  final List<double> bands; // valores entre 0.0 y 1.0
  final double bass; // energía de graves (0.0 - 1.0)

  const VisualizerData({
    required this.bands,
    required this.bass,
  });
}
