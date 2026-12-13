import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet con detalles y acciones de una canción.
class SongDetailSheet extends ConsumerStatefulWidget {
  final Song song;
  final List<Song>? queue;
  final int? queueIndex;

  const SongDetailSheet({
    super.key,
    required this.song,
    this.queue,
    this.queueIndex,
  });

  static void show(
    BuildContext context,
    Song song, {
    List<Song>? queue,
    int? queueIndex,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => SongDetailSheet(
        song: song,
        queue: queue,
        queueIndex: queueIndex,
      ),
    );
  }

  @override
  ConsumerState<SongDetailSheet> createState() => _SongDetailSheetState();
}

class _SongDetailSheetState extends ConsumerState<SongDetailSheet> {
  bool _showPlaylistPicker = false;
  List<PlaylistInfo> _playlists = [];
  bool _loadingPlaylists = false;

  String _formatDuration(int ms) {
    final duration = Duration(milliseconds: ms);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return 'Hoy';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _loadPlaylists() async {
    setState(() => _loadingPlaylists = true);
    final repo = ref.read(songRepositoryProvider);
    final playlists = await repo.getAllPlaylists();
    if (mounted) {
      setState(() {
        _playlists = playlists;
        _loadingPlaylists = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final favorites = ref.watch(favoritesProvider);
    final isFavorite = favorites.any((f) => f.id == song.id);
    final playerState = ref.watch(audioPlayerServiceProvider);
    final isCurrentSong = playerState.currentSong?.id == song.id;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.surfaceDark,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Song info
              Row(
                children: [
                  // Album art
                  AlbumArtWidget(
                    audioId: int.tryParse(song.id) ?? 0,
                    size: 80,
                  ),
                  const SizedBox(width: 16),
                  // Title & artist
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                        if (song.album != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            song.album!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Metadata chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetadataChip(
                    icon: Icons.access_time_rounded,
                    label: _formatDuration(song.durationMs),
                  ),
                  _MetadataChip(
                    icon: Icons.calendar_today_rounded,
                    label: _formatDate(song.dateAdded),
                  ),
                  if (song.trackNumber > 0)
                    _MetadataChip(
                      icon: Icons.music_note_rounded,
                      label: '${song.trackNumber} plays',
                    ),
                ],
              ),
              const SizedBox(height: 24),

              // Primary actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Favorite
                  _ActionButton(
                    icon: isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    label: isFavorite ? 'Favorito' : 'Favorito',
                    color: isFavorite ? Colors.redAccent : AppTheme.textPrimary,
                    onTap: () {
                      ref.read(libraryProvider.notifier).toggleFavorite(song.id);
                      HapticFeedback.lightImpact();
                    },
                  ),
                  // Add to playlist
                  _ActionButton(
                    icon: Icons.playlist_add_rounded,
                    label: 'Playlist',
                    color: AppTheme.primary,
                    onTap: () {
                      setState(() => _showPlaylistPicker = !_showPlaylistPicker);
                      if (_showPlaylistPicker && _playlists.isEmpty) {
                        _loadPlaylists();
                      }
                    },
                  ),
                  // Share (copy path)
                  _ActionButton(
                    icon: Icons.share_rounded,
                    label: 'Compartir',
                    color: AppTheme.accent,
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: song.data));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Ruta copiada al portapapeles'),
                          backgroundColor: AppTheme.cardDark,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Playlist picker
              if (_showPlaylistPicker) _buildPlaylistPicker(song),

              // Song details
              const Text(
                'Detalles',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _DetailRow(label: 'Título', value: song.title),
                    _DetailRow(label: 'Artista', value: song.artist),
                    if (song.album != null)
                      _DetailRow(label: 'Álbum', value: song.album!),
                    _DetailRow(
                        label: 'Duración',
                        value: _formatDuration(song.durationMs)),
                    _DetailRow(
                      label: 'Agregada',
                      value: _formatDate(song.dateAdded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlaylistPicker(Song song) {
    if (_loadingPlaylists) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Agregar a playlist',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (_playlists.isEmpty)
            const Text(
              'No tienes playlists aún.\nCrea una desde la pestaña de playlists.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            )
          else
            ..._playlists.map((playlist) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.queue_music_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    playlist.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    '${playlist.songCount} canciones',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppTheme.primary,
                    size: 22,
                  ),
                  onTap: () async {
                    final repo = ref.read(songRepositoryProvider);
                    await repo.addSongToPlaylist(playlist.id, song.id);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Agregada a "${playlist.name}"'),
                          backgroundColor: AppTheme.cardDark,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                      setState(() => _showPlaylistPicker = false);
                    }
                  },
                )),
        ],
      ),
    );
  }
}

// ────────────────────────── Sub-widgets ──────────────────────────

class _MetadataChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetadataChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
