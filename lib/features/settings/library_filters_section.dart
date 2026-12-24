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
    final subtitle = TextStyle(color: AppTheme.textSecondary, fontSize: 13);
    final title = TextStyle(
      color: AppTheme.textPrimary,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ocultar audios cortos', style: title),
              const SizedBox(height: 2),
              Text('No mostrar lo que dure esto o menos', style: subtitle),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in LibraryFilters.durationOptions)
                    ChoiceChip(
                      label: Text(s == 0 ? 'No' : '$s s'),
                      selected: filters.minSeconds == s,
                      onSelected: (_) => ref
                          .read(libraryFiltersProvider.notifier)
                          .setMinSeconds(s),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        // Material propio: el ListTile dentro del DecoratedBox con fondo de
        // la tarjeta ocultaría su fondo y sus splashes (error de Flutter).
        Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: Icon(Icons.folder_off_rounded, color: AppTheme.accent),
            title: Text('Carpetas', style: title),
            subtitle: Text(
              filters.excludedFolders.isEmpty
                  ? 'Se muestran todas'
                  : 'Excluidas: ${filters.excludedFolders.length}',
              style: subtitle,
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textSecondary,
            ),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: AppTheme.surfaceDark,
              builder: (_) => const _FoldersSheet(),
            ),
          ),
        ),
        if (filters.isActive)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Text(
              'Canciones ocultas por estos filtros: $hidden. '
              'Favoritos y playlists no cambian.',
              style: subtitle,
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
          children: [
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
