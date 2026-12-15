import 'package:audi_rep/core/widgets/marquee_text.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Barra "Reproduciendo" que se muestra sobre la navegación inferior.
///
/// No ocupa espacio si no hay ninguna canción cargada. Al tocarla abre la
/// pantalla del reproductor/visualizador.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(
      audioPlayerServiceProvider.select((s) => s.currentSong),
    );
    if (song == null) return const SizedBox.shrink();

    final isPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.isPlaying),
    );
    final hasNext = ref.watch(
      audioPlayerServiceProvider.select((s) => s.hasNext),
    );
    final player = ref.read(audioPlayerServiceProvider.notifier);

    // El `bottomNavigationBar` se ancla al fondo físico de la pantalla y
    // recibe el padding de la barra de navegación del sistema: sin SafeArea
    // el contenido queda por debajo de ella (se veía cortado en Carpetas,
    // ver LECCIONES_ERRORES §9 tanda 10). El padding va dentro del Material
    // para que se pinte del mismo color de barra y no aparezca una costura.
    return Material(
      color: AppTheme.navDark,
      child: SafeArea(
        top: false,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => VisualizerScreen(song: song)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _MiniProgress(),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Row(
                  children: [
                    AlbumArtWidget(
                      audioId: int.tryParse(song.id) ?? 0,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            song.title,
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: isPlaying ? 'Pausar' : 'Reproducir',
                      iconSize: 32,
                      color: AppTheme.textPrimary,
                      icon: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      onPressed: player.toggle,
                    ),
                    IconButton(
                      tooltip: 'Siguiente',
                      iconSize: 28,
                      color: AppTheme.textPrimary,
                      disabledColor:
                          AppTheme.textPrimary.withValues(alpha: 0.3),
                      icon: const Icon(Icons.skip_next_rounded),
                      onPressed: hasNext ? player.next : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Línea fina de progreso: es el único widget que se reconstruye con cada
/// actualización de posición.
class _MiniProgress extends ConsumerWidget {
  const _MiniProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(
      audioPlayerServiceProvider.select((s) => s.position),
    );
    final duration = ref.watch(
      audioPlayerServiceProvider.select((s) => s.duration),
    );
    final value = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    return LinearProgressIndicator(
      value: value,
      minHeight: 2,
      backgroundColor: AppTheme.textPrimary.withValues(alpha: 0.15),
      color: AppTheme.primary,
    );
  }
}
