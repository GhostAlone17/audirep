import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter/material.dart';

/// Barra para buscar y ordenar los favoritos, seguida de la lista filtrada.
class FilteredSongs extends StatefulWidget {
  final List<Song> songs;
  final Widget Function(List<Song> visible) builder;

  const FilteredSongs({super.key, required this.songs, required this.builder});

  @override
  State<FilteredSongs> createState() => _FilteredSongsState();
}

class _FilteredSongsState extends State<FilteredSongs> {
  final TextEditingController _text = TextEditingController();
  SortOrder _order = SortOrder.titleAsc;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = filterAndSort(widget.songs, _text.text, _order);
    final selected = sortCriteria.firstWhere(
      (c) => c.$2 == _order || c.$3 == _order,
    );
    final descending = selected.$3 == _order;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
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
              PopupMenuButton<(String, SortOrder, SortOrder)>(
                tooltip: 'Ordenar',
                icon: Icon(
                  descending
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: AppTheme.textSecondary,
                ),
                onSelected: (c) =>
                    setState(() => _order = nextOrder(_order, c)),
                itemBuilder: (_) => [
                  for (final c in sortCriteria)
                    CheckedPopupMenuItem(
                      value: c,
                      checked: c == selected,
                      child: Text(c.$1),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? const Center(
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
