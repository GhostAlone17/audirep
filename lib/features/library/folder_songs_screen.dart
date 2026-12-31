import 'package:audi_rep/features/player/widgets/now_playing.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/folder_groups.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/library/widgets/song_detail_sheet.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Canciones de una carpeta, con "Reproducir todo" y "Aleatorio".
class FolderSongsScreen extends ConsumerWidget {
  final FolderGroup folder;
  const FolderSongsScreen({super.key, required this.folder});

  String _formatDuration(int ms) {
    final d = Duration(milliseconds: ms);
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(audioPlayerServiceProvider.notifier);
    final songs = folder.songs;

    Future<void> playAll({required bool shuffle}) async {
      await player.setShuffle(shuffle);
      await player.playSongFromQueue(songs, 0);
    }

    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Volver',
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppTheme.textPrimary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          folder.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${songs.length} canciones · ${folder.displayPath}',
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
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => playAll(shuffle: false),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Reproducir'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => playAll(shuffle: true),
                      icon: const Icon(Icons.shuffle_rounded),
                      label: const Text('Aleatorio'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SongScrollbar(
                songIds: [for (final s in songs) s.id],
                bottom: 16,
      builder: (controller) => ListView.builder(
        controller: controller,
                padding: EdgeInsets.fromLTRB(8, 0, 8, 16),
                itemCount: songs.length,
                itemBuilder: (context, index) {
                  final Song song = songs[index];
                  return NowPlaying(
                    songId: song.id,
                    builder: (context, current) => ListTile(
                    tileColor: current
                        ? nowPlayingFill(AppTheme.bgDark)
                        : null,
                    leading: NowPlayingArt(
                      current: current,
                      size: 48,
                      child: AlbumArtWidget(
                      audioId: int.tryParse(song.id) ?? 0,
                      size: 48),
                    ),
                    title: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: current ? nowPlayingText : AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    trailing: Text(
                      _formatDuration(song.durationMs),
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () => player.playSongFromQueue(songs, index),
                    onLongPress: () => SongDetailSheet.show(context, song),
                  ),
                  );
                },
              ),
    ),
            ),
          ],
        ),
      ),
    );
  }
}
