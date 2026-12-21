import 'dart:math';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

Paint _stroke(Color c, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = w
  ..color = c;

Paint _fill(Color c) => Paint()..color = c;

abstract class _PulseStyle extends VisualizerStyle {
  final Pulse pulse = Pulse();

  /// Recibe el dato con el ritmo ya procesado (rango estirado + golpe).
  @override
  bool get enhancedRhythm => true;

  @override
  void onActivated() => pulse.syncBeats();

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;
    pulse.update(data);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    draw(canvas, size.width, size.height, data);
    canvas.restore();
  }

  void draw(Canvas canvas, double w, double h, List<double> data);
}

class HorizonStyle extends _PulseStyle {
  @override
  String get name => 'Horizonte neón';

  double _scroll = 0;

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    _scroll = (_scroll + pulse.dt * (0.3 + pulse.level * 1.6)) % 1;
    final y = h * 0.62;
    final sun = h * 0.24 + pulse.kick * h * 0.05;
    final center = Offset(w / 2, y - h * 0.05);
    const pink = Color(0xFFFF3D9A);
    canvas.drawCircle(center, sun * 1.3, _fill(pink.withValues(alpha: 0.2)));
    canvas.drawCircle(center, sun, _fill(pink));
    const n = 32;
    final bw = w / n;
    for (var i = 0; i < n; i++) {
      // Graves al centro y agudos hacia los lados.
      final j = i.isEven ? n ~/ 2 + i ~/ 2 : n ~/ 2 - 1 - i ~/ 2;
      final v = data[i * data.length ~/ n];
      final top = y - h * (0.04 + v * 0.48);
      canvas.drawRect(Rect.fromLTRB(j * bw, top, (j + 1) * bw - 1, y),
          _fill(const Color(0xFF0B0F22)));
      canvas.drawLine(Offset(j * bw, top), Offset((j + 1) * bw - 1, top),
          _stroke(AppTheme.accent, 2));
    }
    for (var i = 0; i < 7; i++) {
      final q = pow((i + _scroll) / 7, 2).toDouble();
      final ly = y + q * (h - y);
      canvas.drawLine(
          Offset(0, ly), Offset(w, ly), _stroke(AppTheme.primary, 1 + q * 2));
    }
    for (var i = -6; i <= 6; i++) {
      canvas.drawLine(Offset(w / 2 + i * w * 0.03, y),
          Offset(w / 2 + i * w * 0.22, h), _stroke(AppTheme.primary, 1));
    }
  }
}

class HighwayStyle extends _PulseStyle {
  @override
  String get name => 'Autopista';

  final List<double> _z = List.generate(36, (i) => i / 36);

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    final y = h * 0.35;
    final road = _stroke(Colors.white.withValues(alpha: 0.25), 2);
    canvas.drawLine(Offset(w / 2, y), Offset(0, h), road);
    canvas.drawLine(Offset(w / 2, y), Offset(w, h), road);
    for (var i = 0; i < _z.length; i++) {
      final old = _z[i];
      final z = (old + pulse.dt * (0.1 + pulse.level * 0.6 + pulse.kick * 1.4)) % 1;
      _z[i] = z;
      if (z < old) continue;
      final side = i.isEven ? 1 : -1;
      Offset at(double v) {
        final q = pow(v, 2.2).toDouble();
        return Offset(w / 2 + side * q * w * 0.42, y + q * (h - y));
      }

      canvas.drawLine(
          at(old),
          at(z),
          _stroke(side > 0 ? const Color(0xFFFF5B5B) : AppTheme.primaryLight,
              1 + z * z * (5 + pulse.kick * 9)));
    }
  }
}

class StringsStyle extends _PulseStyle {
  @override
  String get name => 'Cuerdas';

  final List<double> _amp = List.filled(6, 0);
  double _time = 0;

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    _time += pulse.dt;
    for (var i = 0; i < 6; i++) {
      final e = LiquidStyle.energy(data, i / 6, (i + 1) / 6);
      var a = _amp[i] * exp(-pulse.dt * 3);
      // Cada golpe pulsa todas las cuerdas, sin umbral fijo.
      if (pulse.beat) a = max(a, 0.4 + 0.6 * e);
      _amp[i] = a;
      final y = h * (i + 1) / 7;
      final swing = sin(_time * (30 + i * 7)) * a * h * 0.08;
      final path = Path()..moveTo(0, y);
      for (var x = 5.0; x < w; x += 5) {
        path.lineTo(x, y + sin(x / w * pi * (1 + i % 3)) * swing);
      }
      path.lineTo(w, y);
      canvas.drawPath(
          path,
          _stroke(i.isOdd ? AppTheme.accent : AppTheme.primaryLight,
              2.5 - i * 0.3));
    }
  }
}

class GridStyle extends _PulseStyle {
  @override
  String get name => 'Rejilla elástica';

  List<double> _waves = [];
  double _time = 0;

  @override
  bool get isAnimating => _waves.isNotEmpty;

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    _time += pulse.dt;
    _waves = [
      for (final t in _waves)
        if (t + pulse.dt < 1.4) t + pulse.dt,
      if (pulse.beat) 0,
    ];
    for (var j = 0; j <= 8; j++) {
      for (var i = 0; i <= 18; i++) {
        final x = i / 18 * w, y = j / 8 * h;
        final dx = x - w / 2, dy = y - h / 2;
        final d = max(1.0, sqrt(dx * dx + dy * dy));
        var m = pulse.bass * max(0.0, sin(d / 28 - _time * 9)) * 0.7;
        for (final t in _waves) {
          final k = (d - t * w * 0.55) / 25;
          m += exp(-k * k) * (1 - t / 1.4);
        }
        final push = m * h * 0.09;
        canvas.drawCircle(
            Offset(x + dx / d * push, y + dy / d * push),
            1.5 + min(m, 1.0) * 4,
            _fill(m > 0.25 ? AppTheme.accent : AppTheme.primary));
      }
    }
  }
}

class SpeakerStyle extends _PulseStyle {
  @override
  String get name => 'Altavoz';

  final Spring _cone = Spring(35, 0.3);
  List<double> _rings = [];

  @override
  bool get isAnimating => _cone.moving || _rings.isNotEmpty;

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    if (pulse.beat) _cone.velocity += 4;
    _rings = [
      for (final t in _rings)
        if (t + pulse.dt < 1) t + pulse.dt,
      if (pulse.beat) 0,
    ];
    final v = _cone.step(pulse.bass, pulse.dt);
    final c = Offset(w / 2, h / 2);
    final r = min(w, h) * 0.3;
    for (final t in _rings) {
      canvas.drawCircle(c, r + t * w * 0.3,
          _stroke(AppTheme.accent.withValues(alpha: 1 - t), 3));
    }
    canvas.drawCircle(c, r * 1.2, _fill(const Color(0xFF1B222D)));
    canvas.drawCircle(c, r * (0.7 + v * 0.45), _fill(AppTheme.primary));
    canvas.drawCircle(c, r * (0.25 + v * 0.4), _fill(const Color(0xFFDCEEFF)));
  }
}

class HelixStyle extends _PulseStyle {
  @override
  String get name => 'Hélice';

  double _angle = 0;

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    _angle += pulse.dt * (1 + pulse.level * 3 + pulse.kick * 5);
    const n = 32;
    for (var i = 0; i < n; i++) {
      final x = (i + 0.5) * w / n;
      final p = _angle + i * 0.38;
      final v = data[i * data.length ~/ n];
      final dy = sin(p) * h * (0.1 + v * 0.3 + pulse.kick * 0.05);
      canvas.drawLine(Offset(x, h / 2 + dy), Offset(x, h / 2 - dy),
          _stroke(AppTheme.primaryLight.withValues(alpha: 0.2), 1.5));
      for (final side in const [1, -1]) {
        final at = Offset(x, h / 2 + dy * side);
        final color = side > 0 ? AppTheme.accent : AppTheme.primary;
        final r = min(3 + (cos(p) * side + 1) * 2, w / n * 0.7);
        canvas.drawCircle(at, r * 1.9, _fill(color.withValues(alpha: 0.18)));
        canvas.drawCircle(at, r, _fill(color));
      }
    }
  }
}

class LightningStyle extends _PulseStyle {
  @override
  String get name => 'Rayos';

  double _time = 0;

  @override
  void draw(Canvas canvas, double w, double h, List<double> data) {
    _time += pulse.dt * (4 + pulse.level * 9);
    final zones = [pulse.bass, pulse.mid, pulse.high];
    final colors = [AppTheme.primary, AppTheme.accent, AppTheme.primaryLight];
    final pad = min(20.0, w * 0.06);
    for (var j = 0; j < 3; j++) {
      final path = Path()..moveTo(pad, h / 2);
      for (var i = 1; i <= 60; i++) {
        final x = i / 60;
        final noise = sin(x * 17 + _time * (2 + j)) +
            0.6 * sin(x * 41 - _time * (3 + j)) +
            0.4 * sin(x * 89 + _time * 5);
        final amp = h * (0.02 + zones[j] * 0.11 + pulse.kick * 0.02);
        path.lineTo(
            pad + x * (w - pad * 2), h / 2 + noise * sin(x * pi) * amp);
      }
      final width = 1.2 + zones[j] * 1.2 + pulse.kick * 1.2;
      canvas.drawPath(
          path, _stroke(colors[j].withValues(alpha: 0.22), width * 3.5));
      canvas.drawPath(path, _stroke(colors[j], width));
    }
    final node = min(h * 0.12, 6 + pulse.bass * 8 + pulse.kick * 5);
    canvas.drawCircle(Offset(pad, h / 2), node, _fill(Colors.white));
    canvas.drawCircle(Offset(w - pad, h / 2), node, _fill(Colors.white));
  }
}
