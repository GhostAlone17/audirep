import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/favorites/favorites_sort.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:audi_rep/features/library/sort_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Barra para buscar y ordenar los favoritos, seguida de la lista filtrada.
class FilteredSongs extends ConsumerStatefulWidget {
  final List<Song> songs;
  final Widget Function(List<Song> visible) builder;

  const FilteredSongs({super.key, required this.songs, required this.builder});

  @override
  ConsumerState<FilteredSongs> createState() => _FilteredSongsState();
}

class _FilteredSongsState extends ConsumerState<FilteredSongs> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // El orden vive en un proveedor con persistencia: al volver de otra
    // sección o al reiniciar la app sigue igual.
    final order = ref.watch(favoritesSortProvider);
    final notifier = ref.read(favoritesSortProvider.notifier);
    final visible = filterAndSort(widget.songs, _text.text, order);

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Buscar en favoritos',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _text.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar texto',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(_text.clear),
                          ),
                  ),
                ),
              ),
              // Mismo menú "Ordenar por" que Biblioteca: una hoja con chips que
              // no se corta. Aquí era un popup flotante (PopupMenuButton) que se
              // salía de la pantalla con tamaño de letra grande.
              IconButton(
                tooltip: 'Ordenar por',
                onPressed: () => showSortSheet(
                  context,
                  current: order,
                  onSelected: (o) => notifier.select(o),
                ),
                icon: Icon(
                  Icons.sort_rounded,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    'Ningún favorito coincide',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : widget.builder(visible),
        ),
      ],
    );
  }
}
