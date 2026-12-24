import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Recuadro tocable con borde punteado, para las acciones de "agregar".
class DashedBox extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double radius;

  const DashedBox({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashPainter(AppTheme.primary, radius),
      child: Material(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashPainter(this.color, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 11) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color || old.radius != radius;
}
