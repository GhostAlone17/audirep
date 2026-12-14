import 'package:audi_rep/core/files/file_actions.dart';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/hidden_songs.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/selection_state.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/playlists/playlist_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// Barra de acciones que aparece encima de la navegación mientras hay una
/// selección múltiple activa.
class SelectionBar extends ConsumerWidget {
  const SelectionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(selectedSongsProvider);
    if (songs.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: AppTheme.navDark,
        border: Border(
          top: BorderSide(color: AppTheme.primary.withValues(alpha: 0.4)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${songs.length} seleccionada${songs.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    ref.read(selectionProvider.notifier).clear(),
                child: Text(
                  'Cancelar',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Action(
                  icon: Icons.playlist_add_rounded,
                  label: 'Playlist',
                  color: AppTheme.primary,
                  onTap: () => showPlaylistPickerFor(context, songs),
                ),
                _Action(
                  icon: Icons.queue_music_rounded,
                  label: 'A la cola',
                  color: AppTheme.primaryLight,
                  onTap: () => _enqueue(context, ref, songs),
                ),
                _Action(
                  icon: Icons.share_rounded,
                  label: 'Compartir',
                  color: AppTheme.accent,
                  onTap: () => _share(context, ref, songs),
                ),
                _Action(
                  icon: Icons.visibility_off_rounded,
                  label: 'Ocultar',
                  color: AppTheme.textPrimary,
                  onTap: () => _hide(context, ref, songs),
                ),
                _Action(
                  icon: Icons.delete_rounded,
                  label: 'Borrar',
                  color: Colors.redAccent,
                  onTap: () => _delete(context, ref, songs),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toast(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: AppTheme.cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _enqueue(
    BuildContext context,
    WidgetRef ref,
    List<Song> songs,
  ) async {
    final added = await ref
        .read(audioPlayerServiceProvider.notifier)
        .enqueue(songs);
    if (!context.mounted) return;
    ref.read(selectionProvider.notifier).clear();
    _toast(context, '$added canciones agregadas a la cola');
  }

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    List<Song> songs,
  ) async {
    final ids = [
      for (final s in songs)
        if (int.tryParse(s.id) != null) int.parse(s.id),
    ];
    final ok = await ref.read(fileActionsProvider).share(ids);
    if (!context.mounted) return;
    ref.read(selectionProvider.notifier).clear();
    if (!ok) _toast(context, 'No se pudo abrir el menú para compartir');
  }

  Future<void> _hide(
    BuildContext context,
    WidgetRef ref,
    List<Song> songs,
  ) async {
    final ids = [for (final s in songs) s.id];
    await ref.read(hiddenSongsProvider.notifier).hide(ids);
    if (!context.mounted) return;
    ref.read(selectionProvider.notifier).clear();
    _toast(context, '${songs.length} quitadas de la biblioteca');
  }

  /// Borrado: el usuario confirma en la app y, en Android 11+, el sistema
  /// vuelve a preguntar con su propio diálogo antes de borrar de verdad.
  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    List<Song> songs,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          songs.length == 1
              ? '¿Borrar "${songs.first.title}"?'
              : '¿Borrar ${songs.length} archivos?',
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
    if (confirmed != true || !context.mounted) return;

    // Android 10 y anteriores borran con WRITE_EXTERNAL_STORAGE; sin él
    // `delete` devolvería false sin avisar.
    final sdk = await ref.read(audioNativeBridgeProvider).getSdkInt();
    if (sdk > 0 && sdk < 30) {
      var status = await Permission.storage.status;
      if (!status.isGranted) status = await Permission.storage.request();
      if (!status.isGranted) {
        if (context.mounted) {
          _toast(context, 'Se necesita permiso de almacenamiento para borrar');
        }
        return;
      }
    }

    final actions = ref.read(fileActionsProvider);
    var deleted = 0;
    for (final song in songs) {
      final ok = await actions.delete(
        audioId: int.tryParse(song.id) ?? 0,
        path: song.data,
      );
      if (ok) deleted++;
    }

    if (!context.mounted) return;
    ref.read(selectionProvider.notifier).clear();
    if (deleted == 0) {
      _toast(context, 'No se pudo borrar el archivo');
      return;
    }
    _toast(
      context,
      deleted == songs.length
          ? '$deleted archivo${deleted == 1 ? '' : 's'} borrado'
              '${deleted == 1 ? '' : 's'}'
          : 'Se borraron $deleted de ${songs.length}',
    );
    // Quita de la biblioteca lo que ya no existe en el dispositivo.
    await ref.read(libraryProvider.notifier).rescanDevice();
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _Action({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 68,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
