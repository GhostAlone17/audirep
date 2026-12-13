import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/visualizer/visualizer_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla de ondas a pantalla completa con selector de estilos.
class VisualizerScreen extends ConsumerStatefulWidget {
  final Song song;

  const VisualizerScreen({super.key, required this.song});

  @override
  ConsumerState<VisualizerScreen> createState() => _VisualizerScreenState();
}

class _VisualizerScreenState extends ConsumerState<VisualizerScreen> {
  int _styleIndex = 0;
  final List<String> _styleNames = ['Barras', 'Radial', 'Partículas', 'Osciloscopio'];

  @override
  Widget build(BuildContext context) {
    final audioService = ref.watch(audioPlayerServiceProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Stack(
        children: [
          // Visualizador
          Center(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: audioService,
                builder: (context, child) {
                  return StreamBuilder<List<double>>(
                    stream: audioService.visualizerStream,
                    builder: (context, snapshot) {
                      final data = snapshot.data ?? List.filled(32, 0.0);
                      return CustomPaint(
                        size: Size.infinite,
                        painter: VisualizerPainter(
                          style: _getStyle(_styleIndex),
                          data: data,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),

          // Selector de estilo (arriba)
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButton<int>(
                  value: _styleIndex,
                  dropdownColor: Colors.black87,
                  style: const TextStyle(color: Colors.white),
                  underline: const SizedBox(),
                  items: List.generate(_styleNames.length, (i) {
                    return DropdownMenuItem(
                      value: i,
                      child: Text(_styleNames[i]),
                    );
                  }),
                  onChanged: (value) {
                    if (value != null) setState(() => _styleIndex = value);
                  },
                ),
              ),
            ),
          ),

          // Título y artista
          Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  widget.song.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.song.artist,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Controles
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.skip_previous, color: Colors.white, size: 32),
                  onPressed: () => ref.read(audioPlayerServiceProvider.notifier).previous(),
                ),
                IconButton(
                  icon: Icon(
                    audioService.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 48,
                  ),
                  onPressed: () => ref.read(audioPlayerServiceProvider.notifier).toggle(),
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next, color: Colors.white, size: 32),
                  onPressed: () => ref.read(audioPlayerServiceProvider.notifier).next(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  VisualizerStyle _getStyle(int index) {
    switch (index) {
      case 1:
        return RadialStyle();
      case 2:
        return ParticlesStyle();
      case 3:
        return OscilloscopeStyle();
      default:
        return BarsStyle();
    }
  }
}
