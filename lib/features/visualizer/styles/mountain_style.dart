import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Onda "Montaña": silueta rellena que sube y baja con la energía del
/// espectro (suavizada en el tiempo), con el contorno brillante encima.
class MountainStyle extends VisualizerStyle {
  @override
  String get name => 'Montaña';

  /// Al activarse sincroniza el contador de golpes (evita el fantasma).
  @override
  void onActivated() => _pulse.syncBeats();

  /// Si es null se usa el color del tema.
  final Color? color;

  MountainStyle({this.color});

  final Pulse _pulse = Pulse();
  final Stopwatch _clock = Stopwatch()..start();
  int _lastUs = 0;
  List<double> _smooth = List.filled(0, 0);

  /// Media móvil de 3 vecinos (en el rango de datos).
  static double smoothedAt(List<double> smooth, int i) {
    var sum = 0.0;
    var n = 0;
    for (var j = i - 1; j <= i + 1; j++) {
      if (j >= 0 && j < smooth.length) {
        sum += smooth[j];
        n++;
      }
    }
    return n == 0 ? 0 : sum / n;
  }

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;

    // Suavizado temporal: el contorno no tiembla con cada captura del FFT.
    final now = _clock.elapsedMicroseconds;
    final dt = ((now - _lastUs) / 1e6).clamp(0.0, 0.1);
    _lastUs = now;
    if (_smooth.length != data.length) _smooth = List.filled(data.length, 0);
    final alpha = (dt * 24).clamp(0.0, 1.0);
    _pulse.update(data);
    for (var i = 0; i < data.length; i++) {
      _smooth[i] += (data[i].clamp(0.0, 1.0) - _smooth[i]) * alpha;
    }

    final base = color ?? AppTheme.primary;
    final pad = size.height * 0.04;
    final usable = size.height - pad;
    final step = size.width / (_smooth.length - 1).clamp(1, 1 << 30);

    Offset point(int i) {
      final v = smoothedAt(_smooth, i.clamp(0, _smooth.length - 1)) *
          (0.8 + 0.2 * _pulse.kick);
      return Offset(
        (i * step).clamp(0.0, size.width),
        size.height - pad - v * usable * 0.92,
      );
    }

    void addCrest(Path path) {
      final first = point(0);
      path.moveTo(0, first.dy);
      for (var i = 1; i < _smooth.length; i++) {
        final a = point(i - 1);
        final b = point(i);
        final midX = (a.dx + b.dx) / 2;
        path.cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
      }
      path.lineTo(size.width, point(_smooth.length - 1).dy);
    }

    // Relleno con degradado hacia abajo.
    final fill = Path();
    addCrest(fill);
    fill
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            base.withValues(alpha: 0.42),
            base.withValues(alpha: 0.03),
          ],
        ).createShader(Offset.zero & size),
    );

    // Contorno brillante de la cresta.
    final crest = Path();
    addCrest(crest);
    canvas.drawPath(
      crest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = (AppTheme.primaryLight).withValues(alpha: 0.9),
    );
  }
}
