import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Ráfagas": racimos de barritas separados por huecos, simétricas
/// alrededor de la línea central. Más aire que las barras seguidas.
class BurstStyle extends VisualizerStyle {
  @override
  String get name => 'Ráfagas';

  /// Si es null se usa el color del tema.
  final Color? color;

  /// Racimos de barritas (6 × 4 = 24 barritas en total).
  static const int clusterCount = 6;
  static const int perCluster = 4;

  BurstStyle({this.color});

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    const gapIn = 2.5; // hueco entre barritas del mismo racimo
    const gapOut = 9.0; // hueco entre racimos
    final pad = (size.width * 0.03).clamp(2.0, 8.0);
    final usable = size.width - pad * 2;
    const bars = clusterCount * perCluster;
    // 18 huecos internos (4×3) + 5 huecos entre racimos.
    final barWidth =
        (usable - gapIn * (bars - clusterCount) - gapOut * (clusterCount - 1)) /
            bars;
    if (barWidth <= 0) return;

    final radius = Radius.circular(barWidth / 2);
    final centerY = size.height / 2;
    const idleHeight = 3.0;
    final maxHalf = centerY - idleHeight;
    if (maxHalf <= 0) return;
    final base = color ?? AppTheme.primary;

    for (var k = 0; k < bars; k++) {
      final cluster = k ~/ perCluster;
      final within = k % perCluster;
      // Se reparten los 32 bins del FFT entre las 24 barritas.
      final idx = (k * data.length / bars).floor().clamp(0, data.length - 1);
      final value = data[idx].clamp(0.0, 1.0);

      final x = pad +
          cluster * (barWidth * perCluster + gapIn * (perCluster - 1) + gapOut) +
          within * (barWidth + gapIn);
      final half = idleHeight + maxHalf * value;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, centerY - half, barWidth, half * 2),
          radius,
        ),
        Paint()
          ..color = Color.lerp(base, AppTheme.accent, value) ?? base,
      );
    }

    // Línea central de referencia.
    canvas.drawLine(
      Offset(0, centerY),
      Offset(size.width, centerY),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..strokeWidth = 1.5,
    );
  }
}
