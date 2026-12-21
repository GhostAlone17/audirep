import 'dart:async';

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
        _smoother.setTarget(data);
        _wake();
      },
      onError: (_) {}, // sin permiso o sin plugin: se queda en reposo
    );
  }

  @override
  void didUpdateWidget(LiveVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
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
