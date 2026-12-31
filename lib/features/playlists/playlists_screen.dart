import 'package:audi_rep/features/player/widgets/now_playing.dart';
import 'dart:io';

import 'package:audi_rep/core/widgets/dashed_box.dart';
import 'package:audi_rep/core/widgets/icon_row.dart';
import 'package:audi_rep/core/files/file_actions.dart';
import 'package:audi_rep/core/widgets/fast_scrollbar.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:audi_rep/features/library/sort_sheet.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/playlists/playlist_covers.dart';
import 'package:audi_rep/features/playlists/playlists_revision.dart';
import 'package:audi_rep/features/playlists/playlist_sort.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla de playlists con CRUD completo.
class PlaylistsScreen extends ConsumerStatefulWidget {
  /// true = se muestra dentro de la pestaña de la biblioteca (sin encabezado).
  final bool embedded;

  const PlaylistsScreen({super.key, this.embedded = false});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  List<PlaylistInfo> _playlists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    final repo = ref.read(songRepositoryProvider);
    final playlists = await repo.getAllPlaylists();
    if (mounted) {
      setState(() {
        _playlists = playlists;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playlistsRevisionProvider, (_, __) => _loadPlaylists());
    if (widget.embedded) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: DashedBox(
              onTap: _showCreateDialog,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: IconRow(
                  icon: Icons.add_rounded,
                  title: 'Nueva playlist',
                  subtitle: 'Ponle nombre y carátula',
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _buildContent()),
        ],
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Playlists',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                  // Botón crear
                  GestureDetector(
                    onTap: _showCreateDialog,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Lista
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }
    return _playlists.isEmpty ? _buildEmptyState() : _buildPlaylistList();
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.playlist_play_rounded,
                size: 56,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Sin playlists',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Crea tu primera playlist para\norganizar tu música',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _showCreateDialog,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Crear playlist'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistList() {
    return FastScrollbar(
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
      itemCount: _playlists.length,
      itemBuilder: (context, index) {
        final playlist = _playlists[index];
        return _PlaylistTile(
          playlist: playlist,
          onTap: () => _openPlaylist(playlist),
          onDelete: () => _deletePlaylist(playlist),
          onEdit: () => _showEditDialog(playlist),
        );
      },
    ),
    );
  }

  void _showCreateDialog() {
    showDialog<({String name, String description})>(
      context: context,
      builder: (_) => const _PlaylistDialog(),
    ).then((_) => _loadPlaylists());
  }

  void _showEditDialog(PlaylistInfo playlist) {
    showDialog<({String name, String description})>(
      context: context,
      builder: (_) => _PlaylistDialog(playlist: playlist),
    ).then((_) => _loadPlaylists());
  }

  Future<void> _deletePlaylist(PlaylistInfo playlist) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          '¿Eliminar playlist?',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 20),
        ),
        content: Text(
          '¿Estás seguro de eliminar "${playlist.name}"?\n\nEsta acción no se puede deshacer.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(songRepositoryProvider);
      await repo.deletePlaylist(playlist.id);
      _loadPlaylists();
    }
  }

  void _openPlaylist(PlaylistInfo playlist) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PlaylistDetailScreen(
          playlist: playlist,
          onChanged: _loadPlaylists,
        ),
      ),
    );
  }
}

// ────────────────────────── Playlist Dialog ──────────────────────────

/// Diálogo para crear o editar una playlist, con carátula opcional.
///
/// En crear, la carátula se guarda recién cuando la base devuelve el id
/// (si no, quedaría huérfana en preferencias).
class _PlaylistDialog extends ConsumerStatefulWidget {
  final PlaylistInfo? playlist;

  /// Valores iniciales cuando se abre desde una pantalla que ya muestra un
  /// nombre distinto al de la lista (por ejemplo, tras editar una vez).
  final String? initialName;
  final String? initialDescription;

  const _PlaylistDialog({this.playlist, this.initialName, this.initialDescription});

  @override
  ConsumerState<_PlaylistDialog> createState() => _PlaylistDialogState();
}

class _PlaylistDialogState extends ConsumerState<_PlaylistDialog> {
  late final TextEditingController _name;
  late final TextEditingController _desc;

  /// Ruta elegida en esta sesión (null = sin cambios respecto a lo guardado).
  String? _pickedPath;

  bool get _isEditing => widget.playlist != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.initialName ?? widget.playlist?.name ?? '',
    );
    _desc = TextEditingController(
      text: widget.initialDescription ?? widget.playlist?.description ?? '',
    );
    if (_isEditing) {
      _pickedPath = ref.read(playlistCoversProvider)['${widget.playlist!.id}'];
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final path = await ref.read(fileActionsProvider).pickImage();
    if (path == null) return; // el usuario canceló
    setState(() => _pickedPath = path);
  }

  void _removeCover() => setState(() => _pickedPath = null);

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      labelText: hint,
      labelStyle: TextStyle(color: AppTheme.textSecondary),
      filled: true,
      fillColor: AppTheme.cardDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final repo = ref.read(songRepositoryProvider);

    int id;
    if (_isEditing) {
      id = widget.playlist!.id;
      await repo.updatePlaylist(
        id,
        name: name,
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      );
    } else {
      id = await repo.createPlaylist(
        name,
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      );
    }

    // La carátula se guarda con el id definitivo.
    final covers = ref.read(playlistCoversProvider.notifier);
    final current = ref.read(playlistCoversProvider)['$id'];
    if (_pickedPath != null && _pickedPath != current) {
      await covers.setCover(id, _pickedPath!);
    } else if (_pickedPath == null && current != null) {
      await covers.removeCover(id);
    }

    if (mounted) {
      // Devuelve lo guardado para que la pantalla que lo pidió actualice su
      // cabecera sin tener que recargar la lista entera.
      Navigator.pop(context, (name: name, description: _desc.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEditing ? 'Editar playlist' : 'Nueva playlist';
    final placeholder = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_rounded,
            color: AppTheme.primary, size: 40),
        const SizedBox(height: 8),
        Text('Elegir carátula', style: TextStyle(color: AppTheme.primary)),
      ],
    );

    return Dialog.fullscreen(
      backgroundColor: AppTheme.bgDark,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Cancelar',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 16),
                  children: [
                    Center(
                      child: SizedBox(
                        width: 180,
                        height: 180,
                        child: DashedBox(
                          radius: 28,
                          onTap: _pickCover,
                          child: _pickedPath == null
                              ? placeholder
                              : Image.file(
                                  File(_pickedPath!),
                                  width: 180,
                                  height: 180,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => placeholder,
                                ),
                        ),
                      ),
                    ),
                    if (_pickedPath != null)
                      Center(
                        child: TextButton.icon(
                          onPressed: _removeCover,
                          icon: const Icon(Icons.close_rounded,
                              size: 18, color: Colors.redAccent),
                          label: const Text('Quitar carátula',
                              style: TextStyle(color: Colors.redAccent)),
                        ),
                      ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(color: AppTheme.textPrimary),
                      decoration: _fieldDecoration('Nombre'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _desc,
                      style: TextStyle(color: AppTheme.textPrimary),
                      decoration: _fieldDecoration(
                        _isEditing ? 'Descripción' : 'Descripción (opcional)',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Sin nombre no hay nada que guardar: el botón se ve apagado.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _name,
                builder: (context, value, _) => ElevatedButton(
                  onPressed: value.text.trim().isEmpty ? null : _save,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: Text(_isEditing ? 'Guardar' : 'Crear playlist'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ────────────────────────── Playlist Tile ──────────────────────────

class _PlaylistTile extends ConsumerWidget {
  final PlaylistInfo playlist;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _PlaylistTile({
    required this.playlist,
    required this.onTap,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Carátula propia si la hay; si no, el degradado de siempre.
    final coverPath =
        ref.watch(playlistCoversProvider)['${playlist.id}'];
    final hasCover = coverPath != null && File(coverPath).existsSync();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Carátula o icono
            Container(
              width: 52,
              height: 52,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: hasCover
                    ? null
                    : LinearGradient(
                        colors: [AppTheme.primary, AppTheme.primaryLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: hasCover
                  ? Image.file(
                      File(coverPath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.queue_music_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    )
                  : const Icon(
                      Icons.queue_music_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${playlist.songCount} canciones',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Menú
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert_rounded,
                color: AppTheme.textSecondary,
                size: 20,
              ),
              color: AppTheme.surfaceDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded,
                          color: AppTheme.textPrimary, size: 20),
                      SizedBox(width: 10),
                      Text('Editar',
                          style: TextStyle(color: AppTheme.textPrimary)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_rounded,
                          color: Colors.redAccent, size: 20),
                      SizedBox(width: 10),
                      Text('Eliminar',
                          style: TextStyle(color: Colors.redAccent)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ────────────────────────── Playlist Detail ──────────────────────────

class _PlaylistDetailScreen extends ConsumerStatefulWidget {
  final PlaylistInfo playlist;
  final VoidCallback onChanged;

  const _PlaylistDetailScreen({
    required this.playlist,
    required this.onChanged,
  });

  @override
  ConsumerState<_PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<_PlaylistDetailScreen> {
  List<Song> _songs = [];
  bool _loading = true;

  /// Nombre y descripción que se muestran aquí: se actualizan al editar sin
  /// volver a la lista (el objeto `widget.playlist` no cambia).
  late String _name;
  late String? _description;

  @override
  void initState() {
    super.initState();
    _name = widget.playlist.name;
    _description = widget.playlist.description;
    _loadSongs();
  }

  /// Renombra/redefine la playlist desde la propia cabecera.
  Future<void> _editPlaylist() async {
    final result = await showDialog<({String name, String description})>(
      context: context,
      builder: (_) => _PlaylistDialog(
        playlist: widget.playlist,
        initialName: _name,
        initialDescription: _description ?? '',
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _name = result.name;
      _description = result.description.isEmpty ? null : result.description;
    });
    // Avisa a la lista de atrás para que se refresque al volver.
    widget.onChanged();
  }

  Future<void> _loadSongs() async {
    final repo = ref.read(songRepositoryProvider);
    final songs = await repo.getSongsInPlaylist(widget.playlist.id);
    if (mounted) {
      setState(() {
        _songs = songs;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Orden propio de esta playlist (persistido por id, como Favoritos) y
    // la lista ya ordenada: se reproduce y se lista en el mismo orden visible.
    ref.listen(playlistsRevisionProvider, (_, __) => _loadSongs());
    final order = ref.watch(playlistSortProvider(widget.playlist.id));
    final visible = sortSongs(_songs, order);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      widget.onChanged();
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_songs.length} canciones',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Ordenar por: la misma hoja compartida de Biblioteca y
                  // Favoritos (chips que no se cortan con letra grande).
                  IconButton(
                    tooltip: 'Ordenar por',
                    onPressed: () => showSortSheet(
                      context,
                      current: order,
                      onSelected: (o) => ref
                          .read(playlistSortProvider(widget.playlist.id).notifier)
                          .select(o),
                    ),
                    icon: Icon(
                      Icons.sort_rounded,
                      color: AppTheme.textSecondary,
                      size: 20,
                    ),
                  ),
                  // Editar nombre/descripción sin volver a la lista
                  IconButton(
                    tooltip: 'Editar nombre',
                    onPressed: _editPlaylist,
                    icon: Icon(
                      Icons.edit_rounded,
                      color: AppTheme.textSecondary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Play all
                  if (visible.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        ref
                            .read(audioPlayerServiceProvider.notifier)
                            .playSongFromQueue(visible, 0);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                VisualizerScreen(song: visible.first),
                          ),
                        );
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.4),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Songs
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primary,
                      ),
                    )
                  : _songs.isEmpty
                      ? _buildEmptyState()
                      : _buildSongList(visible),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.music_off_rounded,
                size: 48,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Playlist vacía',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Agrega canciones desde la biblioteca',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Lista ya ordenada: los índices de reproducción coinciden con lo que
  /// se ve en pantalla (si no, tocar la tercera fila reproduciría otra).
  Widget _buildSongList(List<Song> visible) {
    return SongScrollbar(
      songIds: [for (final s in visible) s.id], bottom: 40,
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final song = visible[index];
        return _PlaylistSongTile(
          song: song,
          index: index,
          onTap: () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(visible, index);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: song),
              ),
            );
          },
          onRemove: () async {
            final repo = ref.read(songRepositoryProvider);
            await repo.removeSongFromPlaylist(widget.playlist.id, song.id);
            _loadSongs();
          },
        );
      },
    ),
    );
  }
}

// ────────────────────────── Playlist Song Tile ──────────────────────────

class _PlaylistSongTile extends StatelessWidget {
  final Song song;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _PlaylistSongTile({
    required this.song,
    required this.index,
    required this.onTap,
    required this.onRemove,
  });

  String _formatDuration(int ms) {
    final duration = Duration(milliseconds: ms);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) =>
      NowPlaying(songId: song.id, builder: _tile);

  Widget _tile(BuildContext context, bool current) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 6),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: current
              ? nowPlayingFill(AppTheme.cardDark)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Index
            SizedBox(
              width: 24,
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 8),
            NowPlayingArt(
              current: current,
              size: 40,
              child: AlbumArtWidget(
              key: ValueKey(song.id),
              audioId: int.tryParse(song.id) ?? 0,
              size: 40),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: current ? nowPlayingText : AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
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
            // Duration
            Text(
              _formatDuration(song.durationMs),
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 8),
            // Remove
            GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: Colors.redAccent,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
