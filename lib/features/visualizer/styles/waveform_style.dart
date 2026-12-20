import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Onda clásica": el waveform de siempre — barras simétricas alrededor
/// de una línea central con puntas redondeadas, al estilo de las plataformas
/// de audio.
class WaveformStyle extends VisualizerStyle {
  @override
  String get name => 'Onda clásica';

  /// Si es null se usa el color del tema.
  final Color? color;
  final double spacing;

  WaveformStyle({this.color, this.spacing = 3.0});

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    final count = data.length;
    final barWidth = (size.width - spacing * (count - 1)) / count;
    if (barWidth <= 0) return;
    final radius = Radius.circular(barWidth / 2);
    final centerY = size.height / 2;
    const idleHeight = 3.0;
    final maxHalf = centerY - idleHeight;
    if (maxHalf <= 0) return;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.primaryLight,
          color ?? AppTheme.primary,
        ],
      ).createShader(Offset.zero & size);

    for (var i = 0; i < count; i++) {
      final value = data[i].clamp(0.0, 1.0);
      final half = idleHeight + maxHalf * value;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * (barWidth + spacing),
            centerY - half,
            barWidth,
            half * 2,
          ),
          radius,
        ),
        paint,
      );
    }

    // Línea central de referencia.
    canvas.drawLine(
      Offset(0, centerY),
      Offset(size.width, centerY),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..strokeWidth = 1.5,
    );
  }
}
