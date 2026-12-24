import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cola actual: lo que suena y lo que viene, en el orden en que va a sonar.
/// Las pendientes se reordenan arrastrando las tres líneas; el cambio solo
/// afecta a la cola, no a la biblioteca ni a las playlists.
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
  /// Clave estable por canción; si una está repetida en la cola, la cuenta de
  /// apariciones las distingue.
  List<Key> _keys(List<Song> songs) {
    final seen = <String, int>{};
    return [
      for (final song in songs)
        ValueKey('${song.id}#${seen.update(song.id, (n) => n + 1, ifAbsent: () => 0)}'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.read(audioPlayerServiceProvider.notifier);
    // Se repinta al cambiar la canción o la cola (no en cada segundo).
    ref.watch(audioPlayerServiceProvider.select(
      (s) => (s.currentSong?.id, s.hasNext, s.shuffle),
    ));

    final order = player.queuePlayOrder;
    final position = player.queuePosition;
    final hasCurrent = position >= 0 && position < order.length;
    final base = position + 1;
    final upcoming = hasCurrent ? order.sublist(base) : const <Song>[];
    final keys = _keys(upcoming);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: order.isEmpty
          ? Center(
              child: Text(
                'No hay canciones en cola',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(bottom: 16),
                    header: _Header(
                      current: hasCurrent ? order[position] : null,
                      upcomingCount: upcoming.length,
                    ),
                    itemCount: upcoming.length,
                    proxyDecorator: (child, index, animation) => Material(
                      color: AppTheme.cardDarkHover,
                      elevation: 6,
                      shadowColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: AppTheme.primary),
                      ),
                      child: child,
                    ),
                    onReorderItem: (oldIndex, newIndex) {
                      // onReorderItem ya entrega newIndex ajustado tras
                      // quitar la fila (posición final): sin el newIndex--
                      // que pedía el onReorder, hoy deprecado.
                      player.moveInQueue(base + oldIndex, base + newIndex);
                      setState(() {});
                    },
                    itemBuilder: (context, i) {
                      final song = upcoming[i];
                      return _QueueRow(
                        key: keys[i],
                        index: i,
                        song: song,
                        onTap: () => player.playQueueAt(base + i),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                  child: Text(
                    upcoming.isEmpty
                        ? 'No hay más canciones a continuación.'
                        : 'Mantén ☰ y arrastra. Toca una canción para reproducirla.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.current, required this.upcomingCount});

  final Song? current;
  final int upcomingCount;

  @override
  Widget build(BuildContext context) {
    final song = current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Text(
            'Cola actual',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (song != null) ...[
          const _SectionLabel('Sonando ahora'),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                AlbumArtWidget(audioId: int.tryParse(song.id) ?? 0, size: 48),
                const SizedBox(width: 12),
                Expanded(child: _SongText(song, highlighted: true)),
                Icon(Icons.graphic_eq_rounded, color: AppTheme.primaryLight),
              ],
            ),
          ),
        ],
        _SectionLabel('A continuación · $upcomingCount'),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        text,
        style: TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SongText extends StatelessWidget {
  const _SongText(this.song, {this.highlighted = false});

  final Song song;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: highlighted ? AppTheme.primaryLight : AppTheme.textPrimary,
            fontSize: 15,
            fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          song.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

/// Fila de una canción pendiente: toca para reproducirla, arrastra las tres
/// líneas para moverla.
class _QueueRow extends StatelessWidget {
  const _QueueRow({
    super.key,
    required this.index,
    required this.song,
    required this.onTap,
  });

  final int index;
  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 4, 6),
        child: Row(
          children: [
            AlbumArtWidget(audioId: int.tryParse(song.id) ?? 0, size: 44),
            const SizedBox(width: 12),
            Expanded(child: _SongText(song)),
            ReorderableDragStartListener(
              index: index,
              child: Semantics(
                label: 'Arrastrar para mover ${song.title}',
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
