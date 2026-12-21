import 'dart:async';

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

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _subscription = widget.stream.listen(
      (data) {
        if (!widget.isPlaying) return;
        // El procesador corre SIEMPRE: alimenta el contador de golpes que
        // leen todos los estilos con Pulse. El dato estirado solo se usa si
        // el estilo lo pide (enhancedRhythm), para no tocar el dibujo de
        // los clásicos.
        final processed = _rhythm.process(data);
        _smoother.setTarget(widget.style.enhancedRhythm ? processed : data);
        _wake();
      },
      onError: (_) {}, // sin permiso o sin plugin: se queda en reposo
    );
    widget.style.onActivated();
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
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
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
