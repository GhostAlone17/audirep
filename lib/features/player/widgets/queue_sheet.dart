import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lista de reproducción actual; tocar una canción salta a ella.
void showQueueSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.surfaceDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _QueueSheet(),
  );
}

class _QueueSheet extends ConsumerStatefulWidget {
  const _QueueSheet();

  @override
  ConsumerState<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<_QueueSheet> {
  static const double _rowHeight = 64;
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final index = ref.read(audioPlayerServiceProvider.notifier).queueIndex;
    // Abre ya posicionada en la canción actual, con dos filas de contexto.
    _scroll = ScrollController(
      initialScrollOffset:
          ((index - 2) * _rowHeight).clamp(0.0, double.infinity).toDouble(),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.read(audioPlayerServiceProvider.notifier);
    final currentId = ref.watch(
      audioPlayerServiceProvider.select((s) => s.currentSong?.id),
    );
    final songs = player.queueSongs;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'En cola',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${songs.length} canciones',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: songs.isEmpty
                ? const Center(
                    child: Text(
                      'No hay canciones en cola',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  )
                : RawScrollbar(
                    controller: _scroll,
                    interactive: true,
                    thickness: 7,
                    radius: const Radius.circular(4),
                    minThumbLength: 56,
                    thumbColor: AppTheme.primary.withValues(alpha: 0.8),
                    child: ListView.builder(
                    controller: _scroll,
                    itemExtent: _rowHeight,
                    itemCount: songs.length,
                    itemBuilder: (context, i) {
                      final song = songs[i];
                      final isCurrent = song.id == currentId;
                      return ListTile(
                        leading: AlbumArtWidget(
                          audioId: int.tryParse(song.id) ?? 0,
                          size: 44,
                        ),
                        title: Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isCurrent
                                ? AppTheme.primaryLight
                                : AppTheme.textPrimary,
                            fontWeight:
                                isCurrent ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: isCurrent
                            ? Icon(Icons.graphic_eq_rounded,
                                color: AppTheme.primaryLight)
                            : null,
                        onTap: () => player.playSongFromQueue(songs, i),
                      );
                    },
                  ),
                  ),
          ),
        ],
      ),
    );
  }
}
