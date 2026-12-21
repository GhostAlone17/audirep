import 'dart:async';

import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:audi_rep/features/visualizer/rhythm_processor.dart';
import 'package:audi_rep/features/visualizer/spectrum_smoother.dart';
import 'package:audi_rep/features/visualizer/visualizer_painter.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Dibuja [style] animado a la frecuencia de la pantalla.
class LiveVisualizer extends StatefulWidget {
  final Stream<List<double>> stream;
  final VisualizerStyle style;
  final bool isPlaying;

  const LiveVisualizer({
    super.key,
    required this.stream,
    required this.style,
    required this.isPlaying,
  });

  @override
  State<LiveVisualizer> createState() => _LiveVisualizerState();
}

class _LiveVisualizerState extends State<LiveVisualizer>
    with SingleTickerProviderStateMixin {
  final SpectrumSmoother _smoother = SpectrumSmoother();
  final RhythmProcessor _rhythm = RhythmProcessor();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  StreamSubscription<List<double>>? _subscription;
  Duration _last = Duration.zero;
  BeatChart? _chart;
  int _next = 0, _lastMs = 0, _fedMs = 0;

  /// Con la canción analizada, el espectro y los golpes salen de ahí, según la
  /// posición de reproducción y sin esperar a la captura de Android.
  void _followChart() {
    final chart = BeatSync.chart;
    RhythmProcessor.external = chart != null;
    _smoother.precise = chart?.bands != null;
    if (chart == null) return;
    final ms = BeatSync.now();
    // Canción nueva o salto: se recoloca sin disparar los golpes atrasados.
    if (!identical(chart, _chart) || ms < _lastMs - 100 || ms > _lastMs + 1000) {
      _chart = chart;
      _next = chart.indexAfter(ms);
    }
    _lastMs = ms;
    var hit = false;
    while (_next < chart.notes.length && chart.notes[_next].ms <= ms) {
      if (chart.notes[_next].lane < 2) hit = true;
      _next++;
    }
    if (hit) RhythmProcessor.beats++;
    // El procesador está ajustado a unas 20 lecturas por segundo; un golpe
    // entra al momento.
    final frame = chart.bandsAt(ms);
    if (frame != null && (hit || (ms - _fedMs).abs() >= 45)) {
      _fedMs = ms;
      _feed(frame);
    }
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _subscription = widget.stream.listen(
      (data) {
        if (!widget.isPlaying) return;
        // Despierta el ticker ANTES de la guarda del modo analizado: sin esto,
        // al reanudar (o al abrir una canción ya analizada) nadie arrancaría
        // el ticker y el visualizador se quedaría congelado en ceros.
        _wake();
        // Con la canción analizada el espectro entra por _followChart.
        if (BeatSync.chart?.bands != null) return;
        _feed(data);
      },
      onError: (_) {}, // sin permiso o sin plugin: se queda en reposo
    );
    widget.style.onActivated();
  }

  void _feed(List<double> data) {
    // El procesador corre SIEMPRE: alimenta el contador de golpes que leen los
    // estilos con Pulse. El dato estirado solo se usa si el estilo lo pide.
    final processed = _rhythm.process(data);
    _smoother.setTarget(widget.style.enhancedRhythm ? processed : data);
  }

  @override
  void didUpdateWidget(LiveVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style != oldWidget.style) {
      // Al cambiar de estilo se sincroniza su contador de golpes para no
      // arrancar con un golpe fantasma.
      widget.style.onActivated();
    }
    if (!widget.isPlaying && oldWidget.isPlaying) {
      _smoother.rest();
      _wake();
    }
    if (widget.isPlaying && !oldWidget.isPlaying) {
      // Reanudar: si el modo analizado corta el feed del listener, el ticker
      // debe arrancar aquí.
      _wake();
    }
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (widget.isPlaying) _followChart();
    final moving = _smoother.tick(dt == 0 ? 1 / 60 : dt);
    _frame.value++;
    // En pausa y ya en reposo no hace falta seguir gastando batería.
    if (!moving && !widget.isPlaying && !widget.style.isAnimating) _ticker.stop();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: VisualizerPainter(
          style: widget.style,
          data: _smoother.values,
          repaint: _frame,
        ),
      ),
    );
  }
}
