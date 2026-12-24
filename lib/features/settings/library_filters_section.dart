import 'package:audi_rep/core/widgets/icon_row.dart';
import 'package:audi_rep/core/widgets/segmented_control.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/folder_groups.dart';
import 'package:audi_rep/features/library/library_filters.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ajustes para ocultar audios cortos y carpetas completas.
class LibraryFiltersSection extends ConsumerWidget {
  const LibraryFiltersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(libraryFiltersProvider);
    final hidden = ref.watch(unfilteredSongsProvider).length -
        ref.watch(librarySongsProvider).length;
    final excluded = filters.excludedFolders.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              IconRow(
                icon: Icons.timer_rounded,
                title: 'Ocultar audios cortos',
                subtitle: filters.minSeconds == 0
                    ? 'Mostrando todo'
                    : 'Ocultando hasta ${filters.minSeconds} s',
              ),
              const SizedBox(height: 14),
              SegmentedControl<int>(
                options: [
                  for (final s in LibraryFilters.durationOptions)
                    (s, s == 0 ? 'No' : '$s', null),
                ],
                value: filters.minSeconds,
                onChanged: (s) => ref
                    .read(libraryFiltersProvider.notifier)
                    .setMinSeconds(s),
              ),
            ],
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        // Material propio: sin él el ripple se pintaría en el Material del
        // Scaffold, por debajo del fondo de la tarjeta, y no se vería.
        Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: AppTheme.surfaceDark,
              builder: (_) => const _FoldersSheet(),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: IconRow(
                icon: Icons.folder_off_rounded,
                title: 'Carpetas',
                subtitle: excluded == 0
                    ? 'Se muestran todas'
                    : 'Excluidas: $excluded',
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ),
        ),
        if (filters.isActive)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              'Canciones ocultas: $hidden. Favoritos y playlists no cambian.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

class _FoldersSheet extends ConsumerWidget {
  const _FoldersSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final excluded = ref.watch(libraryFiltersProvider).excludedFolders;
    final folders = groupSongsByFolder(ref.watch(unfilteredSongsProvider));

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Carpetas visibles',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final folder in folders)
              SwitchListTile(
                title: Text(
                  folder.name,
                  style: TextStyle(color: AppTheme.textPrimary),
                ),
                subtitle: Text(
                  '${folder.displayPath} · ${folder.songs.length}',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                value: !excluded.contains(folder.path),
                activeThumbColor: AppTheme.primary,
                onChanged: (visible) => ref
                    .read(libraryFiltersProvider.notifier)
                    .setFolderExcluded(folder.path, !visible),
              ),
          ],
        ),
      ),
    );
  }
}
