import 'dart:io';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/playlists/playlist_covers.dart';
import 'package:audi_rep/features/playlists/playlists_revision.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hoja inferior para agregar canciones a una playlist existente o a una nueva.
/// La usan el reproductor, el detalle de canción y la selección múltiple.
Future<void> showPlaylistPicker(BuildContext context, Song song) {
  return showPlaylistPickerFor(context, [song]);
}

/// Igual que [showPlaylistPicker] pero con varias canciones a la vez.
Future<void> showPlaylistPickerFor(BuildContext context, List<Song> songs) {
  if (songs.isEmpty) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surfaceDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PlaylistPickerSheet(songs: songs),
  );
}

class _PlaylistPickerSheet extends ConsumerStatefulWidget {
  final List<Song> songs;
  const _PlaylistPickerSheet({required this.songs});

  @override
  ConsumerState<_PlaylistPickerSheet> createState() =>
      _PlaylistPickerSheetState();
}

class _PlaylistPickerSheetState extends ConsumerState<_PlaylistPickerSheet> {
  List<PlaylistInfo> _playlists = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final playlists = await ref.read(songRepositoryProvider).getAllPlaylists();
    if (!mounted) return;
    setState(() {
      _playlists = playlists;
      _loading = false;
    });
  }

  Future<void> _addTo(PlaylistInfo playlist) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final repo = ref.read(songRepositoryProvider);
    // Se toma antes de esperar: la hoja puede cerrarse mientras tanto.
    final revision = ref.read(playlistsRevisionProvider.notifier);
    for (final song in widget.songs) {
      await repo.addSongToPlaylist(playlist.id, song.id);
    }
    revision.state++;
    navigator.pop();
    final n = widget.songs.length;
    _toast(
      messenger,
      n == 1
          ? 'Agregada a "${playlist.name}"'
          : '$n canciones agregadas a "${playlist.name}"',
    );
  }

  Future<void> _createAndAdd() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final repo = ref.read(songRepositoryProvider);

    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NewPlaylistDialog(),
    );
    if (name == null || name.trim().isEmpty) return;

    final revision = ref.read(playlistsRevisionProvider.notifier);
    final id = await repo.createPlaylist(name.trim());
    for (final song in widget.songs) {
      await repo.addSongToPlaylist(id, song.id);
    }
    revision.state++;
    navigator.pop();
    final n = widget.songs.length;
    _toast(
      messenger,
      n == 1
          ? 'Playlist "${name.trim()}" creada con esta canción'
          : 'Playlist "${name.trim()}" creada con $n canciones',
    );
  }

  void _toast(ScaffoldMessengerState messenger, String text) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: AppTheme.cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.7;
    final covers = ref.watch(playlistCoversProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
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
            Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 4),
              child: Text(
                'Agregar a playlist',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                widget.songs.length == 1
                    ? widget.songs.first.title
                    : '${widget.songs.length} canciones seleccionadas',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 24),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white),
              ),
              title: Text(
                'Nueva playlist',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: _createAndAdd,
            ),
            Flexible(
              child: _loading
                  ? Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.primary,
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.only(bottom: 16),
                      itemCount: _playlists.length,
                      itemBuilder: (context, index) {
                        final playlist = _playlists[index];
                        final cover = covers['${playlist.id}'];
                        final icon = Icon(
                          Icons.queue_music_rounded,
                          color: AppTheme.primary,
                        );
                        return ListTile(
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 24),
                          leading: Container(
                            width: 44,
                            height: 44,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: cover == null
                                ? icon
                                : Image.file(
                                    File(cover),
                                    fit: BoxFit.cover,
                                    cacheWidth: 132,
                                    errorBuilder: (_, __, ___) => icon,
                                  ),
                          ),
                          title: Text(
                            playlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            '${playlist.songCount} canciones',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () => _addTo(playlist),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo para escribir el nombre de la nueva playlist.
class _NewPlaylistDialog extends StatefulWidget {
  const _NewPlaylistDialog();

  @override
  State<_NewPlaylistDialog> createState() => _NewPlaylistDialogState();
}

class _NewPlaylistDialogState extends State<_NewPlaylistDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceDark,
      title: Text(
        'Nueva playlist',
        style: TextStyle(color: AppTheme.textPrimary),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        style: TextStyle(color: AppTheme.textPrimary),
        decoration: const InputDecoration(hintText: 'Nombre de la playlist'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _submit, child: const Text('Crear')),
      ],
    );
  }
}
