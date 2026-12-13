import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

class VisualizerPainter extends CustomPainter {
  final VisualizerStyle style;
  final List<double> data;

  VisualizerPainter({required this.style, required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    style.paint(canvas, size, data);
  }

  @override
  bool shouldRepaint(covariant VisualizerPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.data != data;
}
