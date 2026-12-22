import 'dart:math';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:audi_rep/features/visualizer/pulse.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = w
  ..color = c;

/// Nota lista para dibujar. [q]: 0 en el botón, 1 en el extremo lejano.
class NoteView {
  const NoteView(this.lane, this.q, this.alpha, {required this.incoming});
  final int lane;
  final double q, alpha;

  /// true si viene hacia el botón (análisis y detección en vivo).
  final bool incoming;
}

class _Note {
  _Note(this.lane);
  final int lane;
  double age = 0;
}

/// Base de los mástiles de 5 carriles (graves a la izquierda).
///
/// Con la canción analizada ([BeatSync.chart]) las notas llegan al botón en el
/// golpe. Sin análisis (detección en vivo) el golpe se detecta al momento y
/// la nota desciende del horizonte en [life] segundos: mismo sentido.
abstract class HighwayNotesStyle extends VisualizerStyle {
  static const int lanes = 5;

  final Pulse pulse = Pulse();
  final List<_Note> _notes = [];
  final List<double> _avg = List.filled(lanes, 0);
  final List<double> _cool = List.filled(lanes, 0);

  /// Energía de cada carril y destello de su botón (1 → 0).
  final List<double> energy = List.filled(lanes, 0);
  final List<double> flash = List.filled(lanes, 0);
  double scroll = 0;
  bool _seeded = false;
  BeatChart? _chart;
  int _ms = 0, _lastMs = 0;

  /// Segundos que tarda una nota en vivo en bajar del horizonte a la línea
  /// de golpe. Corto a propósito: el golpe ya sonó al detectarse, así que la
  /// nota desciende entera mientras el destello del beat aún se ve.
  double get life;

  int get noteCount => _notes.length;

  @override
  bool get enhancedRhythm => true;

  @override
  bool get isAnimating => _notes.isNotEmpty || flash.any((f) => f > 0);

  @override
  void onActivated() {
    pulse.syncBeats();
    _notes.clear();
    flash.fillRange(0, lanes, 0);
    _seeded = false;
  }

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty || size.isEmpty) return;
    pulse.update(data);
    final chart = BeatSync.chart;
    final ms = BeatSync.now();
    advance(data, pulse.dt, pulse.beat, chart: chart, ms: ms);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    draw(canvas, size.width, size.height);
    canvas.restore();
  }

  /// Envejece las notas y crea las nuevas. Separado de [paint] para probarlo.
  @visibleForTesting
  void advance(List<double> data, double dt, bool beat,
      {BeatChart? chart, int ms = 0}) {
    final jumped = ms < _lastMs - 100 || ms > _lastMs + 1000;
    final from = _lastMs;
    _lastMs = ms;
    _chart = chart;
    _ms = ms;
    scroll = (scroll + dt * (0.4 + pulse.level * 1.4)) % 1;
    for (final n in _notes) {
      n.age += dt;
    }
    _notes.removeWhere((n) => n.age >= life);

    var fired = false;
    var strongest = -1;
    var best = double.negativeInfinity;
    for (var i = 0; i < lanes; i++) {
      final e = LiquidStyle.energy(data, i / lanes, (i + 1) / lanes);
      if (!_seeded) _avg[i] = e;
      final rise = e - _avg[i];
      _avg[i] += rise * min(1.0, dt * 6);
      energy[i] = e;
      _cool[i] -= dt;
      flash[i] = max(0.0, flash[i] - dt * 5);
      if (chart != null) continue;
      if (e > 0.3 && rise > 0.14 && _cool[i] <= 0) {
        _spawn(i);
        fired = true;
      }
      if (e > 0.08 && rise > best) {
        best = rise;
        strongest = i;
      }
    }
    _seeded = true;
    if (chart != null) {
      _notes.clear();
      if (jumped) return;
      for (var i = chart.indexAfter(from);
          i < chart.notes.length && chart.notes[i].ms <= ms;
          i++) {
        flash[chart.notes[i].lane] = 1;
      }
      return;
    }
    // Todo golpe detectado deja al menos una nota.
    if (beat && !fired && strongest >= 0) _spawn(strongest);
  }

  /// Segundos de anticipación con la canción analizada.
  static const double lead = 1.3;

  List<NoteView> get views {
    final chart = _chart;
    if (chart == null) {
      return [
        for (final n in _notes)
          // Descenso rápido con el mismo sentido que en el análisis: nace en
          // el horizonte y aterriza en la línea de golpe mientras el destello
          // (encendido al detectar el golpe) aún dura. En vivo el futuro no
          // se conoce, por eso baja entero en [life] segundos.
          NoteView(n.lane, 1 - n.age / life, min(1.0, n.age / life * 4),
              incoming: true),
      ];
    }
    final out = <NoteView>[];
    for (var i = chart.indexAfter(_ms); i < chart.notes.length; i++) {
      final q = (chart.notes[i].ms - _ms) / (lead * 1000);
      if (q >= 1) break;
      out.add(NoteView(chart.notes[i].lane, q, min(1.0, (1 - q) * 4),
          incoming: true));
    }
    return out;
  }

  void _spawn(int lane) {
    _notes.add(_Note(lane));
    _cool[lane] = 0.18;
    flash[lane] = 1;
  }

  void draw(Canvas canvas, double w, double h);
}

/// Mástil moderno: perspectiva, gemas de neón y carriles que se encienden.
class NeonFretStyle extends HighwayNotesStyle {
  @override
  String get name => 'Mástil neón';

  @override
  double get life => 0.18;

  static const List<Color> colors = [
    Color(0xFF39FF88),
    Color(0xFFFF3D71),
    Color(0xFFFFE45C),
    Color(0xFF35C8FF),
    Color(0xFFFF8A3D),
  ];

  @override
  void draw(Canvas canvas, double w, double h) {
    final strike = h * 0.82;
    final horizon = h * 0.04;
    final half = min(w * 0.46, h * 1.1);
    final lane = half * 2 / HighwayNotesStyle.lanes;

    // q = 0 en la línea de golpe y 1 en el horizonte; admite negativos.
    double scale(double q) => 1 - 0.75 * q;
    Offset at(double laneEdge, double q) => Offset(
          w / 2 + (laneEdge - 2.5) * lane * scale(q),
          strike - q * (strike - horizon),
        );
    Path strip(double from, double to, double near, double far) => Path()
      ..moveTo(at(from, near).dx, at(from, near).dy)
      ..lineTo(at(from, far).dx, at(from, far).dy)
      ..lineTo(at(to, far).dx, at(to, far).dy)
      ..lineTo(at(to, near).dx, at(to, near).dy)
      ..close();

    final bottom = -(h - strike) / (strike - horizon);
    canvas.drawPath(strip(0, 5, bottom, 1), _fill(const Color(0xFF0A0D1C)));

    for (var i = 0; i < HighwayNotesStyle.lanes; i++) {
      final glow = energy[i] * 0.2 + flash[i] * 0.22;
      canvas.drawPath(strip(i + 0.08, i + 0.92, 0, 1),
          _fill(colors[i].withValues(alpha: glow.clamp(0.0, 1.0))));
    }
    for (var i = 0; i <= HighwayNotesStyle.lanes; i++) {
      final edge = i == 0 || i == HighwayNotesStyle.lanes;
      canvas.drawLine(
          at(i.toDouble(), bottom),
          at(i.toDouble(), 1),
          _line(Colors.white.withValues(alpha: edge ? 0.5 : 0.14),
              edge ? 2 : 1));
    }
    for (var k = 0; k < 6; k++) {
      final q = (k + scroll) / 6;
      canvas.drawLine(at(0, q), at(5, q),
          _line(Colors.white.withValues(alpha: 0.22 * (1 - q)), 1));
    }
    canvas.drawLine(at(0, 0), at(5, 0),
        _line(Colors.white.withValues(alpha: 0.5 + pulse.kick * 0.5),
            2 + pulse.kick * 3));

    // Botones fijos en la línea de golpe.
    for (var i = 0; i < HighwayNotesStyle.lanes; i++) {
      final box = Rect.fromCenter(
          center: at(i + 0.5, 0), width: lane * 0.78, height: lane * 0.38);
      if (flash[i] > 0) {
        canvas.drawOval(box.inflate(lane * 0.2 * flash[i]),
            _fill(colors[i].withValues(alpha: 0.4 * flash[i])));
        canvas.drawOval(box, _fill(colors[i].withValues(alpha: flash[i])));
      }
      canvas.drawOval(box, _line(colors[i], 2.5));
    }

    for (final n in views) {
      final q = n.q;
      final fade = n.alpha;
      final color = colors[n.lane].withValues(alpha: fade);
      final center = at(n.lane + 0.5, q);
      final size = lane * scale(q);
      final tail = n.incoming ? min(1.0, q + 0.15) : max(0.0, q - 0.2);
      canvas.drawLine(at(n.lane + 0.5, tail), center,
          _line(colors[n.lane].withValues(alpha: fade * 0.45), size * 0.16));
      Rect gem(double wide, double tall) => Rect.fromCenter(
          center: center, width: size * wide, height: size * tall);
      canvas.drawOval(
          gem(1, 0.55), _fill(colors[n.lane].withValues(alpha: fade * 0.25)));
      canvas.drawOval(gem(0.68, 0.36), _fill(color));
      canvas.drawOval(gem(0.3, 0.14),
          _fill(Colors.white.withValues(alpha: fade)));
    }
  }
}

/// Órbita: cinco sectores y notas que viajan entre el centro y el anillo.
class OrbitStyle extends HighwayNotesStyle {
  @override
  String get name => 'Órbita de notas';

  @override
  double get life => 0.18;

  @override
  void draw(Canvas canvas, double w, double h) {
    const colors = NeonFretStyle.colors;
    const sector = pi * 2 / HighwayNotesStyle.lanes;
    final center = Offset(w / 2, h / 2);
    final radius = min(w, h) * 0.4;
    double angle(int i) => -pi / 2 + i * sector;
    void arc(double r, int i, double half, Color c, double width) =>
        canvas.drawArc(Rect.fromCircle(center: center, radius: r),
            angle(i) - half, half * 2, false, _line(c, width));

    canvas.drawCircle(
        center,
        radius * (0.2 + pulse.kick * 0.07),
        _fill(const Color(0xFF35C8FF)
            .withValues(alpha: 0.12 + pulse.kick * 0.25)));
    canvas.drawCircle(center, radius * 0.1,
        _fill(AppTheme.textPrimary.withValues(alpha: 0.2 + pulse.kick * 0.6)));

    for (var i = 0; i < HighwayNotesStyle.lanes; i++) {
      final f = flash[i];
      final edge = angle(i) + sector / 2;
      canvas.drawLine(
          center,
          center + Offset(cos(edge), sin(edge)) * radius * 1.15,
          _line(AppTheme.textSecondary.withValues(alpha: 0.2), 1));
      if (f > 0) {
        arc(radius * (1.08 + (1 - f) * 0.18), i, sector * 0.36,
            colors[i].withValues(alpha: f), 2);
      }
      arc(radius, i, sector * 0.42,
          colors[i].withValues(alpha: 0.45 + f * 0.55), 3 + f * radius * 0.08);
    }

    for (final n in views) {
      final r = radius * (1 - n.q * 0.85);
      final k = r / radius;
      final color = colors[n.lane];
      arc(r, n.lane, sector * 0.3, color.withValues(alpha: n.alpha * 0.28),
          radius * 0.12 * k);
      arc(r, n.lane, sector * 0.27, color.withValues(alpha: n.alpha),
          radius * 0.06 * k);
      arc(r, n.lane, sector * 0.15, AppTheme.textPrimary.withValues(alpha: n.alpha),
          1.5);
    }
  }
}
