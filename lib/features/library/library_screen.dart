import 'package:audi_rep/features/player/widgets/now_playing.dart';
import 'dart:async';
import 'dart:io' show Platform;

import 'package:audi_rep/features/playlists/playlist_picker_sheet.dart';
import 'package:home_widget/home_widget.dart';
import 'package:audi_rep/core/permissions/permissions_service.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/library/sort_sheet.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/equalizer/equalizer_screen.dart';
import 'package:audi_rep/features/favorites/favorites_screen.dart';
import 'package:audi_rep/features/library/folder_songs_screen.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/collection_songs_screen.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/library/widgets/selection_bar.dart';
import 'package:audi_rep/features/library/widgets/song_detail_sheet.dart';
import 'package:audi_rep/features/library/selection_state.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/widgets/mini_player.dart';
import 'package:audi_rep/features/playlists/playlists_screen.dart';
import 'package:audi_rep/features/search/search_screen.dart';
import 'package:audi_rep/features/settings/settings_screen.dart';
import 'package:audi_rep/features/startup/startup_status.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:audi_rep/core/widgets/fast_scrollbar.dart';
import 'package:audi_rep/features/favorites/favorites_filter.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  /// El escaneo quedó pendiente porque aún no había actividad.
  bool _waitingForActivity = false;

  /// null = aún preguntando; true/false = resultado del permiso de audio.
  bool? _permissionGranted;
  SortOrder _sortOrder = SortOrder.titleAsc;
  StreamSubscription<Uri?>? _widgetClicks;

  /// El botón "agregar a playlist" del widget abre la app con este enlace.
  void _onWidgetUri(Uri? uri) {
    if (!mounted || uri?.host != 'playlist') return;
    final song = ref.read(audioPlayerServiceProvider).currentSong;
    if (song != null) unawaited(showPlaylistPicker(context, song));
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid) {
      _widgetClicks = HomeWidget.widgetClicked.listen(_onWidgetUri);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Una selección de una sesión anterior no debe reaparecer al volver.
      ref.read(selectionProvider.notifier).clear();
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
    if (_waitingForActivity) {
      _autoScan(); // primera vez con pantalla: escaneo completo de arranque
      return;
    }
    ref.read(permissionsServiceProvider).hasAudioPermission().then((granted) {
      if (granted && mounted) _autoScan();
    });
  }

  /// Un widget puede arrancar Flutter sin abrir la app. En ese caso no hay
  /// actividad y `on_audio_query` falla ("lateinit property context"), además
  /// de que no se pueden pedir permisos.
  bool get _hasActivity {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
  }

  /// Avisa a la pantalla de carga. Una vez cerrada no vuelve a salir.
  void _setStartup(StartupPhase phase) {
    if (!mounted) return;
    final status = ref.read(startupPhaseProvider.notifier);
    if (status.state != StartupPhase.done) status.state = phase;
  }

  Future<void> _autoScan() async {
    if (_initialScanDone || _scanInProgress) return;
    if (Platform.isAndroid && !_hasActivity) {
      _waitingForActivity = true;
      _setStartup(StartupPhase.waitingForActivity);
      return;
    }
    _waitingForActivity = false;
    _scanInProgress = true;
    try {
      var granted = false;
      try {
        final permissions = ref.read(permissionsServiceProvider);
        _setStartup(StartupPhase.askingPermission);
        granted = await permissions.requestAudioStoragePermission(
          context,
          beforeDialog: () => _setStartup(StartupPhase.done),
        );
      } catch (_) {
        granted = false; // plugin no disponible (p. ej. en pruebas)
      }
      if (!mounted) return;
      setState(() => _permissionGranted = granted);
      if (!granted) return;
      _initialScanDone = true;
      _setStartup(StartupPhase.loading);

      final notifier = ref.read(libraryProvider.notifier);
      await notifier.loadFromDatabase(); // lista guardada: instantánea
      if (mounted) {
        _setStartup(StartupPhase.restoring);
        // Deja lista, en pausa, la última canción donde se quedó.
        await ref
            .read(audioPlayerServiceProvider.notifier)
            .restoreLastSession(ref.read(libraryProvider).songs);
      }
      // Con lista guardada se entra ya y el escaneo sigue dentro de la app; la
      // primera vez se espera a tener canciones.
      if (mounted && ref.read(libraryProvider).songs.isNotEmpty) {
        _setStartup(StartupPhase.done);
      }
      if (Platform.isAndroid) {
        _onWidgetUri(await HomeWidget.initiallyLaunchedFromHomeWidget());
      }
      if (mounted) await notifier.rescanDevice(); // sincroniza cambios
      _setStartup(StartupPhase.done);
      // Al final, para que el diálogo no tape la carga de la biblioteca.
      if (granted && mounted) {
        await ref
            .read(permissionsServiceProvider)
            .requestNotificationPermission();
      }
    } finally {
      // También si se negó el permiso o algo falló: nunca quedarse cargando.
      _setStartup(StartupPhase.done);
      _scanInProgress = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClicks?.cancel();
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
      bottomNavigationBar: _buildBottomNav(
        ref.watch(selectionActiveProvider),
      ),
    );
  }

  // ──────────────────────────── Header ────────────────────────────

  Widget _buildHeader(List<Song> songs, bool isScanning, List<Song> favorites) {
    // Durante la selección múltiple el encabezado se convierte en la barra de
    // selección: contar, seleccionar todo y cerrar.
    if (ref.watch(selectionActiveProvider)) {
      final count = ref.watch(selectionProvider).length;
      return Padding(
        padding: EdgeInsets.fromLTRB(12, 16, 12, 0),
        child: Row(
          children: [
            _HeaderButton(
              icon: Icons.close_rounded,
              tooltip: 'Cerrar selección',
              onTap: () => ref.read(selectionProvider.notifier).clear(),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$count seleccionada${count == 1 ? '' : 's'}',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            _HeaderButton(
              icon: Icons.select_all_rounded,
              tooltip: 'Seleccionar todo',
              onTap: () => ref.read(selectionProvider.notifier).selectAll(songs),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ref.watch(unfilteredSongsProvider).isEmpty
                      ? 'Preparando…'
                      : '${songs.length} canciones',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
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
            tooltip: 'Ordenar',
            onTap: _showSortMenu,
          ),
          const SizedBox(width: 2),
          // Scan indicator / refresh
          if (isScanning)
            SizedBox(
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
      margin: EdgeInsets.fromLTRB(20, 16, 20, 0),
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

    // Con filtros puede no verse ninguna canción y aun así haber música:
    // las pestañas (favoritos, playlists) deben seguir ahí.
    if (ref.watch(unfilteredSongsProvider).isEmpty) {
      if (_permissionGranted == false) return _buildPermissionState();
      return (isScanning || _permissionGranted == null)
          ? _buildScanningState()
          : _buildEmptyState();
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _SongsTab(songs: sortSongs(songs, _sortOrder), sortOrder: _sortOrder),
        const _RecentTab(),
        _AlbumsTab(songs: songs),
        _ArtistsTab(songs: songs),
        const _FoldersTab(),
        _FavoritesTab(favorites: favorites),
        const PlaylistsScreen(embedded: true),
      ],
    );
  }

  static const String _sortKey = 'library.sort';

  Future<void> _restoreViewPreferences() async {
    final prefs = ref.read(appPreferencesProvider);
    final sort = await prefs.getString(_sortKey);
    if (!mounted) return;
    setState(() {
      _sortOrder = SortOrder.values.asNameMap()[sort] ?? _sortOrder;
    });
  }

  void _showSortMenu() {
    showSortSheet(
      context,
      current: _sortOrder,
      onSelected: (order) {
        setState(() => _sortOrder = order);
        ref.read(appPreferencesProvider).setString(_sortKey, order.name);
      },
    );
  }

  Widget _buildScanningState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Buscando tu música…',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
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
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20),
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
            Text(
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
              style: TextStyle(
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
                Icons.library_music_rounded,
                size: 56,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Sin canciones aún',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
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
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 56,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Necesitamos acceso a tu música',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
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

  Widget _buildBottomNav(bool selecting) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // La navegación de abajo ya despeja la barra del sistema con su
        // propio SafeArea: aquí se quita el padding para que el MiniPlayer
        // no sume otro hueco del mismo color encima de la navegación.
        MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: const MiniPlayer(),
        ),
        // Con selección activa las acciones en lote sustituyen a la
        // navegación: así no se pierde el contexto de lo seleccionado.
        if (selecting)
          const SelectionBar()
        else
          // Esta pantalla ES "Biblioteca": los demás destinos se abren encima,
          // por eso el índice seleccionado es siempre 0.
          NavigationBar(
          selectedIndex: 0,
          height: 64,
          backgroundColor: AppTheme.navDark,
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
              icon: Icon(Icons.music_note_rounded),
              label: 'Música',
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
  final Color? color;
  final VoidCallback onTap;

  const _HeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppTheme.textSecondary;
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

// ──────────────────────────── Selección ────────────────────────────

/// Marca de "seleccionada" pintada sobre la carátula.
class _SelectedBadge extends StatelessWidget {
  const _SelectedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: AppTheme.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
    );
  }
}

/// Tocar una canción con la selección activa alterna su marca; sin selección
/// reproduce. Se separa para que las distintas pestañas se comporten igual.
void _onSongTap(WidgetRef ref, List<Song> songs, int index, VoidCallback play) {
  if (ref.read(selectionActiveProvider)) {
    ref.read(selectionProvider.notifier).toggle(songs[index].id);
    return;
  }
  play();
}

/// Mantenimiento largo: entra en selección con esa canción; si ya se estaba
/// seleccionando, alterna la marca.
void _onSongLongPress(WidgetRef ref, Song song) {
  final notifier = ref.read(selectionProvider.notifier);
  if (ref.read(selectionActiveProvider)) {
    notifier.toggle(song.id);
  } else {
    notifier.start(song.id);
  }
}

// ──────────────────────────── Songs Tab ────────────────────────────

class _SongsTab extends ConsumerWidget {
  final List<Song> songs;
  final SortOrder sortOrder;

  const _SongsTab({
    required this.songs,
    required this.sortOrder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) return const SizedBox.shrink();

    // Altura fija (rápida), pero crece si el usuario amplió el texto del
    // sistema: 52 (carátula) + 12*2 (padding) + 8 (margen) = 84 a escala 1.0.
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final extraHeight = (38 * textScale - 52).clamp(0.0, 80.0);

    return SongScrollbar(
      songIds: [for (final s in songs) s.id],
      top: 16,
      bottom: 80,
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: songs.length,
      itemExtent: 84 + extraHeight,
      itemBuilder: (context, index) {
        final song = songs[index];
        return _SongTile(
          song: song,
          onTap: () => _onSongTap(ref, songs, index, () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(songs, index);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: song),
              ),
            );
          }),
          onLongPress: () => _onSongLongPress(ref, song),
          onMoreTap: () => SongDetailSheet.show(context, song),
        );
      },
    ),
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
    final selected = ref.watch(selectionProvider.select((ids) => ids.contains(song.id)));
    final current = ref.watch(isNowPlayingProvider(song.id));

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: current
              ? nowPlayingFill(AppTheme.cardDark)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: selected
              ? Border.all(color: AppTheme.primary, width: 2)
              : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NowPlayingArt(
                    current: current,
                    size: 52,
                    child: AlbumArtWidget(
                        audioId: int.tryParse(song.id) ?? 0, size: 52),
                  ),
                  if (selected)
                    const Align(
                      alignment: Alignment.bottomRight,
                      child: _SelectedBadge(),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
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
              style: TextStyle(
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
              icon: Icon(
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

// ──────────────────────────── Albums Tab ───────────────────────────

class _AlbumsTab extends ConsumerWidget {
  final List<Song> songs;
  const _AlbumsTab({required this.songs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albums = ref.watch(albumGroupsProvider);

    if (albums.isEmpty) return const SizedBox.shrink();

    return FastScrollbar(
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final albumName = albums[index].key;
        final albumSongs = albums[index].value;
        final firstSong = albumSongs.first;

        return GestureDetector(
          onTap: () {
            // Abrir la colección en vez de reproducir a ciegas: primero se
            // ve qué contiene el álbum y desde ahí se decide.
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CollectionSongsScreen(
                  title: albumName,
                  subtitle: 'Álbum',
                  songs: albumSongs,
                ),
              ),
            );
          },
          onLongPress: () =>
              SongDetailSheet.show(context, firstSong, queue: albumSongs, queueIndex: 0),
          child: Container(
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.all(12),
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
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${albumSongs.length} canciones',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                  size: 28,
                ),
              ],
            ),
          ),
        );
      },
    ),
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

    return FastScrollbar(
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artistName = artists[index].key;
        final artistSongs = artists[index].value;

        return GestureDetector(
          onTap: () {
            // Igual que un álbum: abrir la lista del artista en lugar de
            // reproducir su primera canción directamente.
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CollectionSongsScreen(
                  title: artistName,
                  subtitle: 'Artista',
                  songs: artistSongs,
                ),
              ),
            );
          },
          child: Container(
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.all(12),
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
                    gradient: LinearGradient(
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
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${artistSongs.length} canciones',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                  size: 28,
                ),
              ],
            ),
          ),
        );
      },
    ),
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

    return FastScrollbar(
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 80),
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
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.all(12),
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
                  child: Icon(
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
                        style: TextStyle(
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
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        );
      },
    ),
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
              padding: EdgeInsets.all(20),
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
            Text(
              'Sin favoritos',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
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

    return FilteredSongs(
      songs: favorites,
      builder: (visible) => SongScrollbar(
      songIds: [for (final s in visible) s.id],
      top: 16,
      bottom: 80,
      builder: (controller) => ListView.builder(
        controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final song = visible[index];
        return _SongTile(
          song: song,
          onTap: () => _onSongTap(ref, visible, index, () {
            ref
                .read(audioPlayerServiceProvider.notifier)
                .playSongFromQueue(visible, index);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: song),
              ),
            );
          }),
          onLongPress: () => _onSongLongPress(ref, song),
          onMoreTap: () => SongDetailSheet.show(context, song),
        );
      },
    ),
    ),
    );
  }
}
