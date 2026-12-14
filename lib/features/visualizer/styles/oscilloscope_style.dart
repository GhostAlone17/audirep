import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo osciloscopio: línea suave que oscila según el espectro y queda
/// plana en silencio.
class OscilloscopeStyle extends VisualizerStyle {
  @override
  String get name => 'Osciloscopio';

  /// Si es null se usa el color del tema.
  final Color? color;
  final double strokeWidth;

  OscilloscopeStyle({
    this.color,
    this.strokeWidth = 2.5,
  });

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.length < 2) return;

    final paint = Paint()
      ..color = color ?? AppTheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;
    final amplitude = size.height * 0.45;
    final step = size.width / (data.length - 1);

    Offset point(int i) {
      final value = data[i].clamp(0.0, 1.0);
      final sign = i.isEven ? 1 : -1;
      return Offset(i * step, centerY - sign * value * amplitude);
    }

    final path = Path()..moveTo(0, point(0).dy);
    for (var i = 1; i < data.length; i++) {
      final a = point(i - 1);
      final b = point(i);
      final midX = (a.dx + b.dx) / 2;
      path.cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
    }
    canvas.drawPath(path, paint);
  }
}
