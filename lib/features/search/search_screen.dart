import 'package:audi_rep/core/widgets/fast_scrollbar.dart';
import 'dart:async';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla de búsqueda con filtros avanzados.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchField = 'all'; // all, title, artist, album
  bool _favoriteOnly = false;
  int? _minDuration; // seconds
  int? _maxDuration; // seconds
  bool _showFilters = false;
  Timer? _debounce;

  final List<Map<String, String>> _searchFields = [
    {'value': 'all', 'label': 'Todo'},
    {'value': 'title', 'label': 'Título'},
    {'value': 'artist', 'label': 'Artista'},
    {'value': 'album', 'label': 'Álbum'},
  ];

  final List<Map<String, dynamic>> _durationPresets = [
    {'label': '< 3 min', 'min': null, 'max': 180},
    {'label': '3-5 min', 'min': 180, 'max': 300},
    {'label': '5-10 min', 'min': 300, 'max': 600},
    {'label': '> 10 min', 'min': 600, 'max': null},
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _performSearch();
    });
  }

  void _performSearch() {
    ref.read(libraryProvider.notifier).searchWithFilters(
          query: _searchController.text.trim(),
          field: _searchField == 'all' ? null : _searchField,
          favoriteOnly: _favoriteOnly,
          minDurationMs: _minDuration != null ? _minDuration! * 1000 : null,
          maxDurationMs: _maxDuration != null ? _maxDuration! * 1000 : null,
        );
  }

  void _clearFilters() {
    setState(() {
      _searchField = 'all';
      _favoriteOnly = false;
      _minDuration = null;
      _maxDuration = null;
    });
    _performSearch();
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchResultsProvider);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  // Back
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Search field
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Buscar canciones...',
                          hintStyle: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppTheme.textSecondary,
                            size: 22,
                          ),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_searchController.text.isNotEmpty)
                                IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    color: AppTheme.textSecondary,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _performSearch();
                                  },
                                ),
                              IconButton(
                                icon: Icon(
                                  Icons.tune_rounded,
                                  color: _showFilters
                                      ? AppTheme.primary
                                      : AppTheme.textSecondary,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() => _showFilters = !_showFilters);
                                },
                              ),
                            ],
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _performSearch(),
                        onChanged: _onSearchChanged,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Filters panel
            // Con el teclado abierto queda poco alto: el panel se desplaza.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.65,
              ),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                child: _showFilters
                    ? SingleChildScrollView(child: _buildFiltersPanel())
                    : const SizedBox(width: double.infinity),
              ),
            ),

            // Results
            Expanded(
              child: results.isEmpty && _searchController.text.isEmpty
                  ? _buildInitialSuggestions()
                  : results.isEmpty
                      ? _buildNoResults()
                      : _buildResults(results),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildFiltersPanel() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search field selector
          const Text(
            'Buscar en',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _searchFields.map((f) {
              final isSelected = _searchField == f['value'];
              return GestureDetector(
                onTap: () {
                  setState(() => _searchField = f['value']!);
                  _performSearch();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primary : AppTheme.cardDarkHover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    f['label']!,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Duration filter
          const Text(
            'Duración',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _durationPresets.map((d) {
              final isSelected = _minDuration == d['min'] &&
                  _maxDuration == d['max'];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _minDuration = null;
                      _maxDuration = null;
                    } else {
                      _minDuration = d['min'];
                      _maxDuration = d['max'];
                    }
                  });
                  _performSearch();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.accent : AppTheme.cardDarkHover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    d['label'],
                    style: TextStyle(
                      color:
                          isSelected ? Colors.white : AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Favorites only toggle
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() => _favoriteOnly = !_favoriteOnly);
                    _performSearch();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _favoriteOnly
                          ? Colors.redAccent.withValues(alpha: 0.15)
                          : AppTheme.cardDarkHover,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _favoriteOnly
                            ? Colors.redAccent
                            : AppTheme.cardDarkHover,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _favoriteOnly
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _favoriteOnly
                              ? Colors.redAccent
                              : AppTheme.textSecondary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Solo favoritos',
                          style: TextStyle(
                            color: _favoriteOnly
                                ? Colors.redAccent
                                : AppTheme.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Clear filters
              GestureDetector(
                onTap: _clearFilters,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDarkHover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.filter_list_off_rounded,
                    color: AppTheme.textSecondary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInitialSuggestions() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_rounded,
              size: 48,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Busca tu música',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Por título, artista o álbum',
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

  Widget _buildNoResults() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 48,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Sin resultados',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Prueba con otros términos\no ajusta los filtros',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildResults(List<Song> results) {
    return FastScrollbar(
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final song = results[index];
        return _SearchResultTile(
          song: song,
          onTap: () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(results, index);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: song),
              ),
            );
          },
        );
      },
    ),
    );
  }
}

// ────────────────────────── Result Tile ──────────────────────────

class _SearchResultTile extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;

  const _SearchResultTile({
    required this.song,
    required this.onTap,
  });

  String _formatDuration(int ms) {
    final duration = Duration(milliseconds: ms);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            AlbumArtWidget(audioId: int.tryParse(song.id) ?? 0, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${song.artist}${song.album != null ? ' • ${song.album}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatDuration(song.durationMs),
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.play_circle_fill_rounded,
              color: AppTheme.primary,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}
