import 'package:audi_rep/core/permissions/permissions_service.dart';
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
  static const List<String> _styleNames = [
    'Barras',
    'Radial',
    'Partículas',
    'Osciloscopio',
  ];

  // Cache styles so they persist across rebuilds (particles keep state).
  late final List<VisualizerStyle> _styles = [
    BarsStyle(),
    RadialStyle(),
    ParticlesStyle(),
    OscilloscopeStyle(),
  ];

  @override
  void initState() {
    super.initState();
    // El Visualizer de Android requiere RECORD_AUDIO. Sin permiso la pantalla
    // sigue funcionando (barras en reposo), solo que sin datos de audio.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final granted = await ref
          .read(permissionsServiceProvider)
          .requestMicrophonePermission(context);
      if (granted && mounted) {
        await ref.read(audioPlayerServiceProvider.notifier).startVisualizer();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Avisa si la canción no se pudo reproducir (archivo borrado, etc.).
    ref.listen<String?>(
      audioPlayerServiceProvider.select((s) => s.errorMessage),
      (prev, next) {
        if (next != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(next)));
        }
      },
    );

    // Use select to only rebuild when isPlaying changes (not on every position tick).
    final isPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.isPlaying),
    );
    final currentSong = ref.watch(
      audioPlayerServiceProvider.select((s) => s.currentSong),
    );
    final song = currentSong ?? widget.song;
    final hasNext = ref.watch(
      audioPlayerServiceProvider.select((s) => s.hasNext),
    );

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Visualizador de fondo (RepaintBoundary isolates it)
          RepaintBoundary(child: _buildVisualizer()),

          // Overlay de información y controles
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context, song),
                const Spacer(),
                _buildBottomControls(
                  isPlaying: isPlaying,
                  hasNext: hasNext,
                  song: song,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualizer() {
    final style = _styles[_styleIndex];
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

  Widget _buildHeader(BuildContext context, Song song) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Tooltip(
            message: 'Volver',
            child: InkResponse(
              onTap: () => Navigator.of(context).pop(),
              radius: 24,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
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
                      color: isSelected
                          ? AppTheme.primary
                          : Colors.transparent,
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
    required bool isPlaying,
    required bool hasNext,
    required Song song,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.7),
            Colors.black.withValues(alpha: 0.9),
          ],
        ),
      ),
      child: Column(
        children: [
          // Song info (static - no rebuild on position change)
          Text(
            song.title,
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
            song.artist,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 24),

          // Isolated progress bar (only this rebuilds on position ticks)
          const _ProgressBar(),
          const SizedBox(height: 24),

          _buildMainControls(isPlaying, hasNext),
        ],
      ),
    );
  }

  Widget _buildMainControls(bool isPlaying, bool hasNext) {
    final player = ref.read(audioPlayerServiceProvider.notifier);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ControlButton(
          icon: Icons.skip_previous_rounded,
          tooltip: 'Anterior',
          onTap: player.previous,
          size: 36,
        ),
        const SizedBox(width: 32),
        Tooltip(
          message: isPlaying ? 'Pausar' : 'Reproducir',
          child: GestureDetector(
            onTap: player.toggle,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.4),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
        ),
        const SizedBox(width: 32),
        _ControlButton(
          icon: Icons.skip_next_rounded,
          tooltip: 'Siguiente',
          // Deshabilitado en la última canción de la cola.
          onTap: hasNext ? player.next : null,
          size: 36,
        ),
      ],
    );
  }
}

/// Barra de progreso aislada: solo ella se reconstruye con la posición.
///
/// Mientras el usuario arrastra, muestra el valor del arrastre y hace UN solo
/// `seek` al soltar (antes hacía un seek por cada movimiento del dedo).
class _ProgressBar extends ConsumerStatefulWidget {
  const _ProgressBar();

  @override
  ConsumerState<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends ConsumerState<_ProgressBar> {
  double? _dragValue; // 0..1 mientras se arrastra

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final position = ref.watch(
      audioPlayerServiceProvider.select((s) => s.position),
    );
    final duration = ref.watch(
      audioPlayerServiceProvider.select((s) => s.duration),
    );

    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;
    final value = (_dragValue ?? progress).clamp(0.0, 1.0);
    final shownPosition = _dragValue != null
        ? Duration(milliseconds: (value * duration.inMilliseconds).round())
        : position;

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
            overlayColor: AppTheme.primary.withValues(alpha: 0.2),
          ),
          child: Slider(
            value: value,
            semanticFormatterCallback: (v) => _formatDuration(
              Duration(milliseconds: (v * duration.inMilliseconds).round()),
            ),
            onChanged: duration == Duration.zero
                ? null
                : (v) => setState(() => _dragValue = v),
            onChangeEnd: (v) async {
              await ref.read(audioPlayerServiceProvider.notifier).seek(
                    Duration(
                      milliseconds: (v * duration.inMilliseconds).round(),
                    ),
                  );
              if (mounted) setState(() => _dragValue = null);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(shownPosition),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                _formatDuration(duration),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Botón de control redondo (mínimo 48x48). Con [onTap] nulo se ve apagado
/// y no responde.
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;

  const _ControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: (size + 16) / 2,
        child: Container(
          width: size + 16,
          height: size + 16,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: enabled ? 0.1 : 0.04),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: enabled ? Colors.white : Colors.white30,
            size: size,
          ),
        ),
      ),
    );
  }
}
