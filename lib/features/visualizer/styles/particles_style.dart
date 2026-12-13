import 'dart:math';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:flutter/material.dart';

/// Estilo de partículas que reaccionan a los graves.
class ParticlesStyle extends VisualizerStyle {
  @override
  String get name => 'Partículas';

  final Color color;
  final int particleCount;
  final Random _random = Random();

  // Partículas persistentes (se reutilizan entre frames).
  late List<Particle> _particles;

  ParticlesStyle({
    this.color = const Color(0xFF6C5CE7),
    this.particleCount = 50,
  }) {
    _particles = List.generate(particleCount, (_) {
      return Particle(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        size: 2.0 + _random.nextDouble() * 3.0,
        speed: 0.5 + _random.nextDouble(),
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size, List<double> data) {
    if (data.isEmpty) return;

    final bassEnergy = data.take(8).fold(0.0, (sum, v) => sum + v) / 8.0;
    final paint = Paint()..color = color;

    for (final p in _particles) {
      // Actualizar posición basada en energía de graves.
      p.y -= (bassEnergy * p.speed) * 0.006;
      if (p.y < 0) p.y = 1.0;

      final px = p.x * size.width;
      final py = p.y * size.height;
      final radius = p.size * (0.5 + bassEnergy * 0.5);

      canvas.drawCircle(Offset(px, py), radius, paint);
    }
  }
}

class Particle {
  double x;
  double y;
  double size;
  double speed;

  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
  });
}
