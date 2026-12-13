import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/visualizer/visualizer_painter.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/particles_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla del visualizador de audio con controles modernos.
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
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(audioPlayerServiceProvider);
    final song = playerState.currentSong ?? widget.song;
    final isPlaying = playerState.isPlaying;
    final position = playerState.position;
    final duration = playerState.duration;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Visualizador de fondo
          _buildVisualizer(song),

          // Overlay de información y controles
          SafeArea(
            child: Column(
              children: [
                // ── Header ──
                _buildHeader(context, song),

                // ── Spacer empuja info abajo ──
                const Spacer(),

                // ── Controles inferiores ──
                _buildBottomControls(
                  playerState: playerState,
                  isPlaying: isPlaying,
                  position: position,
                  duration: duration,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualizer(Song song) {
    final style = _getStyle();
    final playerState = ref.read(audioPlayerServiceProvider);
    return StreamBuilder<List<double>>(
      stream: ref.read(audioPlayerServiceProvider.notifier).visualizerStream,
      builder: (context, snapshot) {
        final bars = snapshot.data ?? List.filled(32, 0.0);
        return CustomPaint(
          painter: VisualizerPainter(
            data: bars,
            style: style,
          ),
        );
      },
    );
  }

  VisualizerStyle _getStyle() {
    switch (_styleIndex) {
      case 0:
        return BarsStyle();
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

  Widget _buildHeader(BuildContext context, Song song) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          // Botón retroceder
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const Spacer(),
          // Selector de estilo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(_styleNames.length, (i) {
                final isSelected = i == _styleIndex;
                return GestureDetector(
                  onTap: () => setState(() => _styleIndex = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _styleNames[i],
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls({
    required dynamic playerState,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withOpacity(0.7),
            Colors.black.withOpacity(0.9),
          ],
        ),
      ),
      child: Column(
        children: [
          // Información de la canción
          Text(
            widget.song.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.song.artist,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 24),

          // Barra de progreso
          _buildProgressBar(position, duration),
          const SizedBox(height: 24),

          // Controles principales
          _buildMainControls(isPlaying),
        ],
      ),
    );
  }

  Widget _buildProgressBar(Duration position, Duration duration) {
    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;

    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: AppTheme.primary,
            inactiveTrackColor: Colors.white24,
            thumbColor: AppTheme.primary,
            overlayColor: AppTheme.primary.withOpacity(0.2),
          ),
          child: Slider(
            value: progress.clamp(0.0, 1.0),
            onChanged: (v) {
              final playerNotifier =
                  ref.read(audioPlayerServiceProvider.notifier);
              playerNotifier.seek(Duration(
                  milliseconds: (v * duration.inMilliseconds).round()));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(position),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              Text(
                _formatDuration(duration),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMainControls(bool isPlaying) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Shuffle / Repeat
        _ControlButton(
          icon: Icons.shuffle_rounded,
          onTap: () {},
          size: 28,
        ),
        const SizedBox(width: 24),
        // Anterior
        _ControlButton(
          icon: Icons.skip_previous_rounded,
          onTap: () => ref.read(audioPlayerServiceProvider.notifier).previous(),
          size: 36,
        ),
        const SizedBox(width: 24),
        // Play/Pause
        GestureDetector(
          onTap: () => ref.read(audioPlayerServiceProvider.notifier).toggle(),
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              isPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
        ),
        const SizedBox(width: 24),
        // Siguiente
        _ControlButton(
          icon: Icons.skip_next_rounded,
          onTap: () => ref.read(audioPlayerServiceProvider.notifier).next(),
          size: 36,
        ),
        const SizedBox(width: 24),
        // Repeat
        _ControlButton(
          icon: Icons.repeat_rounded,
          onTap: () {},
          size: 28,
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// Botón de control redondo.
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _ControlButton({
    required this.icon,
    required this.onTap,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size + 16,
        height: size + 16,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: size),
      ),
    );
  }
}
