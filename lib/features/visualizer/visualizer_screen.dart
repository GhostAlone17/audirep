import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/visualizer/visualizer_painter.dart';
import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/particles_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 600;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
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
                  top: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                  bottom: isSmallScreen ? 80 : 120,
                  left: 16,
                  right: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.song.title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 18 : 24,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.song.artist,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: isSmallScreen ? 14 : 16,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Controles
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.skip_previous,
                          color: Colors.white,
                          size: isSmallScreen ? 28 : 32,
                        ),
                        onPressed: () =>
                            ref.read(audioPlayerServiceProvider.notifier).previous(),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          audioService.isPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                          size: isSmallScreen ? 40 : 48,
                        ),
                        onPressed: () =>
                            ref.read(audioPlayerServiceProvider.notifier).toggle(),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.skip_next,
                          color: Colors.white,
                          size: isSmallScreen ? 28 : 32,
                        ),
                        onPressed: () =>
                            ref.read(audioPlayerServiceProvider.notifier).next(),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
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
