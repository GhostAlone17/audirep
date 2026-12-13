import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

class VisualizerPainter extends CustomPainter {
  final VisualizerStyle style;
  final List<double> data;
  final int _version;

  VisualizerPainter({
    required this.style,
    required this.data,
    Listenable? repaint,
  })  : _version = Object.hash(style.runtimeType, data.length, _dataHash(data)),
        super(repaint: repaint);

  /// Hash del contenido de data para comparación eficiente.
  static int _dataHash(List<double> data) {
    if (data.isEmpty) return 0;
    int hash = 0;
    for (var i = 0; i < data.length; i++) {
      hash = hash * 31 + data[i].hashCode;
    }
    return hash;
  }

  @override
  void paint(Canvas canvas, Size size) {
    style.paint(canvas, size, data);
  }

  @override
  bool shouldRepaint(covariant VisualizerPainter oldDelegate) {
    return oldDelegate._version != _version;
  }
}
