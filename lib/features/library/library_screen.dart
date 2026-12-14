import 'package:audi_rep/core/permissions/permissions_service.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/equalizer/equalizer_screen.dart';
import 'package:audi_rep/features/favorites/favorites_screen.dart';
import 'package:audi_rep/features/library/folder_songs_screen.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/library/widgets/song_detail_sheet.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/widgets/mini_player.dart';
import 'package:audi_rep/features/playlists/playlists_screen.dart';
import 'package:audi_rep/features/search/search_screen.dart';
import 'package:audi_rep/features/settings/settings_screen.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ordenamiento disponible.
enum SortOrder {
  titleAsc,
  titleDesc,
  artistAsc,
  artistDesc,
  dateNewest,
  dateOldest,
  durationShort,
  durationLong,
}

/// Pantalla principal de la biblioteca con pestañas, escaneo automático,
/// favoritos, playlists y búsqueda avanzada.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  bool _initialScanDone = false;
  bool _scanInProgress = false;

  /// null = aún preguntando; true/false = resultado del permiso de audio.
  bool? _permissionGranted;
  SortOrder _sortOrder = SortOrder.titleAsc;
  bool _isGridView = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreViewPreferences();
      _autoScan();
    });
  }

  /// Si el usuario concede el permiso desde Ajustes del sistema, al volver
  /// a la app se escanea automáticamente (sin volver a mostrar diálogos).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_initialScanDone || _scanInProgress) return;
    ref.read(permissionsServiceProvider).hasAudioPermission().then((granted) {
      if (granted && mounted) _autoScan();
    });
  }

  Future<void> _autoScan() async {
    if (_initialScanDone || _scanInProgress) return;
    _scanInProgress = true;
    try {
      var granted = false;
      try {
        granted = await ref
            .read(permissionsServiceProvider)
            .requestAudioStoragePermission(context);
      } catch (_) {
        granted = false; // plugin no disponible (p. ej. en pruebas)
      }
      if (!mounted) return;
      setState(() => _permissionGranted = granted);
      if (!granted) return;
      _initialScanDone = true;

      final notifier = ref.read(libraryProvider.notifier);
      await notifier.loadFromDatabase(); // lista guardada: instantánea
      if (mounted) {
        // Deja lista, en pausa, la última canción donde se quedó.
        await ref
            .read(audioPlayerServiceProvider.notifier)
            .restoreLastSession(ref.read(libraryProvider).songs);
      }
      if (mounted) await notifier.rescanDevice(); // sincroniza cambios
      // Al final, para que el diálogo no tape la carga de la biblioteca.
      if (granted && mounted) {
        await ref
            .read(permissionsServiceProvider)
            .requestNotificationPermission();
      }
    } finally {
      _scanInProgress = false;
    }
  }

  List<Song> _sortSongs(List<Song> songs) {
    final sorted = List<Song>.from(songs);
    switch (_sortOrder) {
      case SortOrder.titleAsc:
        sorted.sort((a, b) => a.titleLower.compareTo(b.titleLower));
      case SortOrder.titleDesc:
        sorted.sort((a, b) => b.titleLower.compareTo(a.titleLower));
      case SortOrder.artistAsc:
        sorted.sort((a, b) => a.artistLower.compareTo(b.artistLower));
      case SortOrder.artistDesc:
        sorted.sort((a, b) => b.artistLower.compareTo(a.artistLower));
      case SortOrder.dateNewest:
        sorted.sort((a, b) => b.fileDate.compareTo(a.fileDate));
      case SortOrder.dateOldest:
        sorted.sort((a, b) => a.fileDate.compareTo(b.fileDate));
      case SortOrder.durationShort:
        sorted.sort((a, b) => a.durationMs.compareTo(b.durationMs));
      case SortOrder.durationLong:
        sorted.sort((a, b) => b.durationMs.compareTo(a.durationMs));
    }
    return sorted;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songs = ref.watch(librarySongsProvider);
    final isScanning = ref.watch(libraryScanningProvider);
    final error = ref.watch(libraryProvider).error;
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(songs, isScanning, favorites),
            _buildTabs(),
            Expanded(
              child: _buildBody(songs, isScanning, error, favorites),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ──────────────────────────── Header ────────────────────────────

  Widget _buildHeader(List<Song> songs, bool isScanning, List<Song> favorites) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  songs.isEmpty ? 'Preparando…' : '${songs.length} canciones',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Biblioteca',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Search
          _HeaderButton(
            icon: Icons.search_rounded,
            tooltip: 'Buscar',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
          const SizedBox(width: 2),
          // Favorites shortcut
          _HeaderButton(
            icon: Icons.favorite_rounded,
            tooltip: 'Favoritos',
            color: favorites.isNotEmpty ? Colors.redAccent : AppTheme.textSecondary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FavoritesScreen()),
            ),
          ),
          const SizedBox(width: 2),
          // Sort
          _HeaderButton(
            icon: Icons.sort_rounded,
            tooltip: 'Ordenar y vista',
            onTap: _showSortMenu,
          ),
          const SizedBox(width: 2),
          // Scan indicator / refresh
          if (isScanning)
            const SizedBox(
              width: 40,
              height: 40,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.primary,
                ),
              ),
            )
          else
            _HeaderButton(
              icon: Icons.refresh_rounded,
              tooltip: 'Buscar música nueva',
              onTap: () =>
                  ref.read(libraryProvider.notifier).rescanDevice(),
            ),
        ],
      ),
    );
  }

  // ──────────────────────────── Tabs ──────────────────────────────

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicator: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: AppTheme.textSecondary,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        tabs: const [
          Tab(text: 'Canciones'),
          Tab(text: 'Recientes'),
          Tab(text: 'Álbumes'),
          Tab(text: 'Artistas'),
          Tab(text: 'Carpetas'),
          Tab(text: 'Favoritos'),
          Tab(text: 'Playlists'),
        ],
      ),
    );
  }

  // ──────────────────────────── Body ──────────────────────────────

  Widget _buildBody(List<Song> songs, bool isScanning, String? error, List<Song> favorites) {
    if (error != null && error.isNotEmpty) {
      return _buildErrorState(error);
    }

    if (songs.isEmpty) {
      if (_permissionGranted == false) return _buildPermissionState();
      return (isScanning || _permissionGranted == null)
          ? _buildScanningState()
          : _buildEmptyState();
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _SongsTab(songs: _sortSongs(songs), isGridView: _isGridView, sortOrder: _sortOrder),
        const _RecentTab(),
        _AlbumsTab(songs: songs),
        _ArtistsTab(songs: songs),
        const _FoldersTab(),
        _FavoritesTab(favorites: favorites),
        _PlaylistsTab(),
      ],
    );
  }

  static const String _sortKey = 'library.sort';
  static const String _viewKey = 'library.view';

  /// Cada criterio con su versión ascendente y descendente.
  static const List<(String, SortOrder, SortOrder)> _sortCriteria = [
    ('Título', SortOrder.titleAsc, SortOrder.titleDesc),
    ('Artista', SortOrder.artistAsc, SortOrder.artistDesc),
    ('Fecha del archivo', SortOrder.dateOldest, SortOrder.dateNewest),
    ('Duración', SortOrder.durationShort, SortOrder.durationLong),
  ];

  Future<void> _restoreViewPreferences() async {
    final prefs = ref.read(appPreferencesProvider);
    final sort = await prefs.getString(_sortKey);
    final view = await prefs.getString(_viewKey);
    if (!mounted) return;
    setState(() {
      _sortOrder = SortOrder.values.asNameMap()[sort] ?? _sortOrder;
      _isGridView = view == 'grid';
    });
  }

  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      // Sin esto la hoja se limita a media pantalla y el contenido se corta.
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          void apply({SortOrder? order, bool? grid}) {
            setState(() {
              _sortOrder = order ?? _sortOrder;
              _isGridView = grid ?? _isGridView;
            });
            setSheetState(() {});
            final prefs = ref.read(appPreferencesProvider);
            prefs.setString(_sortKey, _sortOrder.name);
            prefs.setString(_viewKey, _isGridView ? 'grid' : 'list');
          }

          final current = _sortCriteria.firstWhere(
            (c) => c.$2 == _sortOrder || c.$3 == _sortOrder,
          );
          final descending = current.$3 == _sortOrder;

          Widget chip(String label, bool selected, VoidCallback onTap) {
            return ChoiceChip(
              label: Text(label),
              selected: selected,
              selectedColor: AppTheme.primary,
              showCheckmark: false,
              onSelected: (_) => onTap(),
            );
          }

          Widget section(String title, List<Widget> chips) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: chips),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  section('Vista', [
                    chip('Lista', !_isGridView, () => apply(grid: false)),
                    chip('Cuadrícula', _isGridView, () => apply(grid: true)),
                  ]),
                  section('Ordenar por', [
                    for (final c in _sortCriteria)
                      chip(
                        c.$1,
                        c == current,
                        () => apply(order: descending ? c.$3 : c.$2),
                      ),
                  ]),
                  section('Dirección', [
                    chip('Ascendente', !descending,
                        () => apply(order: current.$2)),
                    chip('Descendente', descending,
                        () => apply(order: current.$3)),
                  ]),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildScanningState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Buscando tu música…',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Esto solo toma unos segundos',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Algo salió mal',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(libraryProvider.notifier).rescanDevice(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.library_music_rounded,
                size: 56,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sin canciones aún',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Agrega archivos de audio a tu dispositivo\ny aparecerán aquí automáticamente',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(libraryProvider.notifier).rescanDevice(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Escanear ahora'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 56,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Necesitamos acceso a tu música',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Concede el permiso de audio para que AudiRep pueda encontrar '
              'y reproducir las canciones de tu dispositivo.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _autoScan(),
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Permitir acceso'),
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────── Bottom Nav ──────────────────────────

  void _onNavSelected(int index) {
    switch (index) {
      case 1:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const EqualizerScreen()),
        );
      case 2:
        final song = ref.read(audioPlayerServiceProvider).currentSong;
        if (song == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Reproduce una canción para ver las ondas'),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => VisualizerScreen(song: song)),
          );
        }
      case 3:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );
    }
  }

  Widget _buildBottomNav() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MiniPlayer(),
        // Esta pantalla ES "Biblioteca": las demás destinos se abren encima,
        // por eso el índice seleccionado es siempre 0.
        NavigationBar(
          selectedIndex: 0,
          height: 64,
          backgroundColor: const Color(0xFF0F0F1A),
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppTheme.primary.withValues(alpha: 0.2),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: _onNavSelected,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.library_music_rounded),
              label: 'Biblioteca',
            ),
            NavigationDestination(
              icon: Icon(Icons.equalizer_rounded),
              label: 'Ecualizador',
            ),
            NavigationDestination(
              icon: Icon(Icons.graphic_eq_rounded),
              label: 'Ondas',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_rounded),
              label: 'Ajustes',
            ),
          ],
        ),
      ],
    );
  }
}

// ──────────────────────────── Header Button ────────────────────────

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _HeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppTheme.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    // Área táctil de 48x48 (mínimo recomendado) con aspecto de 40x40.
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────── Songs Tab ────────────────────────────

class _SongsTab extends ConsumerWidget {
  final List<Song> songs;
  final bool isGridView;
  final SortOrder sortOrder;

  const _SongsTab({
    required this.songs,
    required this.isGridView,
    required this.sortOrder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) return const SizedBox.shrink();

    if (isGridView) {
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200, // 2 columnas en móvil, más en tablet
          childAspectRatio: 0.75,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return _SongGridTile(
            song: song,
            onTap: () {
              ref
                  .read(audioPlayerServiceProvider.notifier)
                  .playSongFromQueue(songs, index);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => VisualizerScreen(song: song),
                ),
              );
            },
            onLongPress: () => SongDetailSheet.show(context, song),
          );
        },
      );
    }

    // Altura fija (rápida), pero crece si el usuario amplió el texto del
    // sistema: 52 (carátula) + 12*2 (padding) + 8 (margen) = 84 a escala 1.0.
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraHeight = (38 * textScale - 52).clamp(0.0, 80.0);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: songs.length,
      itemExtent: 84 + extraHeight,
      itemBuilder: (context, index) {
        final song = songs[index];
        return _SongTile(
          song: song,
          onTap: () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(songs, index);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: song),
              ),
            );
          },
          onLongPress: () => SongDetailSheet.show(context, song),
          onMoreTap: () => SongDetailSheet.show(context, song),
        );
      },
    );
  }
}

// ──────────────────────────── Song Tile ────────────────────────────

class _SongTile extends ConsumerWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMoreTap;

  const _SongTile({
    required this.song,
    required this.onTap,
    required this.onLongPress,
    required this.onMoreTap,
  });

  String _formatDuration(int ms) {
    final duration = Duration(milliseconds: ms);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(song.id)),
    );

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            AlbumArtWidget(audioId: int.tryParse(song.id) ?? 0, size: 52),
            const SizedBox(width: 14),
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Favorite heart
            IconButton(
              tooltip:
                  isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
              onPressed: () =>
                  ref.read(libraryProvider.notifier).toggleFavorite(song.id),
              icon: Icon(
                isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: isFavorite ? Colors.redAccent : AppTheme.textSecondary,
                size: 20,
              ),
            ),
            Text(
              _formatDuration(song.durationMs),
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            // More options
            IconButton(
              tooltip: 'Más opciones',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 48),
              onPressed: onMoreTap,
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppTheme.textSecondary,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────── Song Grid Tile ────────────────────────

class _SongGridTile extends ConsumerWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _SongGridTile({
    required this.song,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(song.id)),
    );

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Album art
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AlbumArtWidget(
                    audioId: int.tryParse(song.id) ?? 0,
                    size: double.infinity,
                  ),
                  // Favorite badge
                  if (isFavorite)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Colors.redAccent,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    song.artist,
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
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────── Albums Tab ───────────────────────────

class _AlbumsTab extends ConsumerWidget {
  final List<Song> songs;
  const _AlbumsTab({required this.songs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albums = ref.watch(albumGroupsProvider);

    if (albums.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final albumName = albums[index].key;
        final albumSongs = albums[index].value;
        final firstSong = albumSongs.first;

        return GestureDetector(
          onTap: () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(albumSongs, 0);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: firstSong),
              ),
            );
          },
          onLongPress: () =>
              SongDetailSheet.show(context, firstSong, queue: albumSongs, queueIndex: 0),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                AlbumArtWidget(
                  audioId: int.tryParse(firstSong.id) ?? 0,
                  size: 52,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        albumName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${albumSongs.length} canciones',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: AppTheme.primary,
                  size: 32,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ──────────────────────────── Artists Tab ──────────────────────────

class _ArtistsTab extends ConsumerWidget {
  final List<Song> songs;
  const _ArtistsTab({required this.songs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artists = ref.watch(artistGroupsProvider);

    if (artists.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artistName = artists[index].key;
        final artistSongs = artists[index].value;

        return GestureDetector(
          onTap: () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(artistSongs, 0);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: artistSongs.first),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        artistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${artistSongs.length} canciones',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: AppTheme.primary,
                  size: 32,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ──────────────────────────── Recent Tab ───────────────────────────

/// Agregadas recientemente (las más nuevas primero).
class _RecentTab extends ConsumerWidget {
  const _RecentTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentSongsProvider);
    if (recent.isEmpty) return const SizedBox.shrink();
    return _SongsTab(
      songs: recent,
      isGridView: false,
      sortOrder: SortOrder.dateNewest,
    );
  }
}

// ──────────────────────────── Folders Tab ──────────────────────────

class _FoldersTab extends ConsumerWidget {
  const _FoldersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(folderGroupsProvider);
    if (folders.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: folders.length,
      itemBuilder: (context, index) {
        final folder = folders[index];
        return GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FolderSongsScreen(folder: folder),
            ),
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.folder_rounded,
                    color: AppTheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        folder.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${folder.songs.length} canciones · ${folder.displayPath}',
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
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ──────────────────────────── Favorites Tab ────────────────────────

class _FavoritesTab extends ConsumerWidget {
  final List<Song> favorites;
  const _FavoritesTab({required this.favorites});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (favorites.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_border_rounded,
                size: 48,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Sin favoritos',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Toca el corazón en cualquier canción',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: favorites.length,
      itemBuilder: (context, index) {
        final song = favorites[index];
        return _SongTile(
          song: song,
          onTap: () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(favorites, index);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: song),
              ),
            );
          },
          onLongPress: () => SongDetailSheet.show(context, song),
          onMoreTap: () => SongDetailSheet.show(context, song),
        );
      },
    );
  }
}

// ──────────────────────────── Playlists Tab ────────────────────────

class _PlaylistsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.queue_music_rounded,
              size: 48,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Gestiona tus playlists',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Crea, edita y organiza\ncolecciones de música',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PlaylistsScreen()),
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Abrir playlists'),
          ),
        ],
      ),
    );
  }
}
