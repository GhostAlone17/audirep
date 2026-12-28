import 'package:audi_rep/core/files/file_actions.dart';
import 'package:audi_rep/core/files/ringtone.dart';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/custom_covers.dart';
import 'package:audi_rep/features/library/hidden_songs.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/library/widgets/ringtone_sheet.dart';
import 'package:audi_rep/features/playlists/playlist_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      // El cierre arrastrando lo maneja la propia hoja (ver _dragY): con el
      // arrastre nativo, la lista interior ganaba el gesto y no pasaba nada.
      enableDrag: false,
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
  /// Desplazamiento vertical arrastrado hacia abajo (en píxeles).
  double _dragY = 0;
  double _dragStartY = 0;
  bool _dragging = false;

  /// Para saber si la lista está en el tope: solo entonces un arrastre hacia
  /// abajo cierra la hoja (si no, primero se debería poder bajar la lista).
  final ScrollController _scroll = ScrollController();

  /// Píxeles que hay que arrastrar para cerrar.
  static const double _closeThreshold = 120;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _endDrag() {
    if (!_dragging) return;
    if (_dragY > _closeThreshold) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _dragging = false;
      _dragY = 0;
    });
  }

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

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: AppTheme.cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Menú de compartir del sistema (en vez de copiar la ruta al portapapeles).
  Future<void> _share() async {
    final id = int.tryParse(widget.song.id);
    final ok =
        await ref.read(fileActionsProvider).share(id == null ? const [] : [id]);
    if (!ok) _toast('No se pudo abrir el menú para compartir');
  }

  /// Elige una imagen y la copia al almacenamiento privado de la app.
  Future<void> _pickCover() async {
    final path = await ref.read(fileActionsProvider).pickImage();
    if (path == null) return; // el usuario canceló: sin aviso
    await ref
        .read(customCoversProvider.notifier)
        .setCover(widget.song.id, path);
    _toast('Carátula actualizada');
  }

  Future<void> _removeCover() async {
    await ref.read(customCoversProvider.notifier).removeCover(widget.song.id);
    _toast('Se quitó la carátula propia');
  }

  /// Oculta la canción de todas las listas sin tocar el archivo.
  Future<void> _hideFromLibrary() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await ref.read(hiddenSongsProvider.notifier).hide([widget.song.id]);
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Quitada de la biblioteca'),
        backgroundColor: AppTheme.cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Borra el archivo. La app pide confirmación y, en Android 11+, el sistema
  /// muestra su propio diálogo antes de borrar.
  Future<void> _deleteFile() async {
    final song = widget.song;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          '¿Borrar "${song.title}"?',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 18),
        ),
        content: Text(
          'El archivo se borrará de tu dispositivo. Esta acción no se puede '
          'deshacer.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Borrar',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Android 10 y anteriores necesitan WRITE_EXTERNAL_STORAGE para borrar.
    final sdk = await ref.read(audioNativeBridgeProvider).getSdkInt();
    if (sdk > 0 && sdk < 30) {
      var status = await Permission.storage.status;
      if (!status.isGranted) status = await Permission.storage.request();
      if (!status.isGranted) {
        _toast('Se necesita permiso de almacenamiento para borrar');
        return;
      }
    }

    final ok = await ref.read(fileActionsProvider).delete(
          audioId: int.tryParse(song.id) ?? 0,
          path: song.data,
        );
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? 'Archivo borrado' : 'No se pudo borrar el archivo'),
        backgroundColor: AppTheme.cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    if (ok) await ref.read(libraryProvider.notifier).rescanDevice();
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(song.id)),
    );
    final hasCustomCover =
        ref.watch(customCoversProvider).containsKey(song.id);
    final extension = fileExtension(song.data);

    // La hoja mide lo que mida su contenido (con tope del 90 % de la pantalla,
    // y desplazable si no cabe), en vez de un alto fijo con mucho vacío.
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        // Arrastrar hacia abajo desde el tope cierra la hoja (Listener en vez
        // de GestureDetector: escucha el puntero aunque la lista gane el gesto).
        child: Listener(
          onPointerDown: (e) => _dragStartY = e.position.dy,
          onPointerMove: (e) {
            final dy = e.position.dy - _dragStartY;
            final atTop = !_scroll.hasClients || _scroll.offset <= 0.5;
            if (dy <= 0 || !atTop) return;
            if (!_dragging) _dragging = true;
            if ((dy - _dragY).abs() < 0.5) return;
            setState(() => _dragY = dy);
          },
          onPointerUp: (_) => _endDrag(),
          onPointerCancel: (_) => _endDrag(),
          child: AnimatedContainer(
            // Mientras se arrastra, sin animación; al soltar, vuelve suave.
            duration: _dragging
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, _dragY, 0),
            transformAlignment: Alignment.topCenter,
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
            mainAxisSize: MainAxisSize.min,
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
                          style: TextStyle(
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
                          style: TextStyle(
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
                            style: TextStyle(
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
                  if (extension.isNotEmpty)
                    _MetadataChip(
                      icon: Icons.audio_file_rounded,
                      label: extension,
                    ),
                  _MetadataChip(
                    icon: Icons.calendar_today_rounded,
                    label: _formatDate(song.fileDate),
                  ),
                  if (song.trackNumber > 0)
                    _MetadataChip(
                      icon: Icons.music_note_rounded,
                      label: 'Pista ${song.trackNumber}',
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
                    onTap: () => showPlaylistPicker(context, song),
                  ),
                  // Share (system menu)
                  _ActionButton(
                    icon: Icons.share_rounded,
                    label: 'Compartir',
                    color: AppTheme.accent,
                    onTap: () => _share(),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Acciones sobre el archivo
              Text(
                'Acciones',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        hasCustomCover
                            ? Icons.image_not_supported_rounded
                            : Icons.image_rounded,
                        color: AppTheme.accent,
                        size: 22,
                      ),
                      title: Text(
                        hasCustomCover
                            ? 'Quitar carátula propia'
                            : 'Elegir carátula',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: hasCustomCover
                          ? Text(
                              'Vuelve a la del archivo',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            )
                          : null,
                      onTap: hasCustomCover ? _removeCover : _pickCover,
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: Icon(
                        Icons.ring_volume_rounded,
                        color: AppTheme.accent,
                        size: 22,
                      ),
                      title: Text(
                        'Usar como tono de llamada',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        'Elige el tramo que sonará',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () => RingtoneSheet.show(context, song),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: Icon(
                        Icons.visibility_off_rounded,
                        color: AppTheme.textPrimary,
                        size: 22,
                      ),
                      title: Text(
                        'Quitar de la biblioteca',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        'El archivo sigue en tu dispositivo',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      onTap: _hideFromLibrary,
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(
                        Icons.delete_rounded,
                        color: Colors.redAccent,
                        size: 22,
                      ),
                      title: const Text(
                        'Borrar archivo',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        'Se borra de tu dispositivo',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      onTap: _deleteFile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Song details
              Text(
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
                    if (extension.isNotEmpty)
                      _DetailRow(label: 'Formato', value: extension),
                    _DetailRow(
                      label: 'Archivo',
                      value: _formatDate(song.fileDate),
                    ),
                  ],
                ),
              ),
            ],
            ),
          ),
        ),
        ),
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
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            style: TextStyle(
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
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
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
