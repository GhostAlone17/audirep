import 'package:audi_rep/core/permissions/permissions_service.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/equalizer/equalizer_screen.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/settings/settings_screen.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla principal de la biblioteca con pestañas y escaneo automático.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedIndex = 0;
  bool _initialScanDone = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoScan());
  }

  /// Escaneo automático al abrir la app: pide permisos y carga la biblioteca.
  /// Los resultados quedan guardados en Drift, así que en sucesivas aperturas
  /// se muestran instantáneamente mientras se actualiza en segundo plano.
  Future<void> _autoScan() async {
    if (_initialScanDone) return;
    _initialScanDone = true;

    final permissions = ref.read(permissionsServiceProvider);
    final granted = await permissions.requestAudioStoragePermission(context);
    if (!granted || !mounted) return;

    final notifier = ref.read(libraryProvider.notifier);

    // 1) Carga inmediata desde la base de datos local (persistida).
    await notifier.loadFromDatabase();

    // 2) Escaneo completo del dispositivo en segundo plano.
    if (mounted) await notifier.rescanDevice();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songs = ref.watch(librarySongsProvider);
    final isScanning = ref.watch(libraryScanningProvider);
    final error = ref.watch(libraryProvider).error;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(songs, isScanning),
            _buildTabs(),
            Expanded(
              child: _buildBody(songs, isScanning, error),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ──────────────────────────── Header ────────────────────────────

  Widget _buildHeader(List<Song> songs, bool isScanning) {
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
                const Text(
                  'Biblioteca',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
          // Botón de búsqueda
          _HeaderButton(
            icon: Icons.search_rounded,
            onTap: () => showSearch(
              context: context,
              delegate: _LibrarySearchDelegate(songs),
            ),
          ),
          const SizedBox(width: 8),
          // Indicador de escaneo / botón recargar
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
        indicator: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: AppTheme.textSecondary,
        tabs: const [
          Tab(text: 'Canciones'),
          Tab(text: 'Álbumes'),
          Tab(text: 'Artistas'),
        ],
      ),
    );
  }

  // ──────────────────────────── Body ──────────────────────────────

  Widget _buildBody(List<Song> songs, bool isScanning, String? error) {
    if (error != null && error.isNotEmpty) {
      return _buildErrorState(error);
    }

    if (songs.isEmpty) {
      return isScanning ? _buildScanningState() : _buildEmptyState();
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _SongsTab(songs: songs),
        _AlbumsTab(songs: songs),
        _ArtistsTab(songs: songs),
      ],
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

  // ────────────────────────── Bottom Nav ──────────────────────────

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F0F1A),
        border: Border(
          top: BorderSide(color: AppTheme.cardDark, width: 1),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EqualizerScreen()),
            );
          } else if (index == 3) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          }
        },
        backgroundColor: Colors.transparent,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music_rounded),
            label: 'Biblioteca',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.equalizer_rounded),
            label: 'Ecualizador',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.graphic_eq_rounded),
            label: 'Ondas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────── Header Button ────────────────────────

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppTheme.textSecondary, size: 20),
      ),
    );
  }
}

// ──────────────────────────── Songs Tab ────────────────────────────

class _SongsTab extends ConsumerWidget {
  final List<Song> songs;
  const _SongsTab({required this.songs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: songs.length,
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
        );
      },
    );
  }
}

// ──────────────────────────── Song Tile ────────────────────────────

class _SongTile extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;

  const _SongTile({required this.song, required this.onTap});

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
            Text(
              _formatDuration(song.durationMs),
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.play_circle_fill_rounded,
              color: AppTheme.primary,
              size: 32,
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
    final albums = <String, List<Song>>{};
    for (final s in songs) {
      final album = s.album ?? 'Sin álbum';
      albums.putIfAbsent(album, () => []).add(s);
    }

    if (albums.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final albumName = albums.keys.elementAt(index);
        final albumSongs = albums[albumName]!;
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
    final artists = <String, List<Song>>{};
    for (final s in songs) {
      artists.putIfAbsent(s.artist, () => []).add(s);
    }

    if (artists.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artistName = artists.keys.elementAt(index);
        final artistSongs = artists[artistName]!;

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

// ──────────────────────────── Search ───────────────────────────────

class _LibrarySearchDelegate extends SearchDelegate<String> {
  final List<Song> allSongs;

  _LibrarySearchDelegate(this.allSongs);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear_rounded),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => close(context, ''),
    );
  }

  List<Song> _filter() {
    return allSongs
        .where((s) =>
            s.title.toLowerCase().contains(query.toLowerCase()) ||
            s.artist.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  Widget _buildResults(BuildContext context) {
    final results = _filter();
    if (results.isEmpty) {
      return const Center(
        child: Text(
          'Sin resultados',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final song = results[index];
        return ListTile(
          title: Text(song.title,
              style: const TextStyle(color: AppTheme.textPrimary)),
          subtitle: Text(song.artist,
              style: const TextStyle(color: AppTheme.textSecondary)),
          onTap: () => close(context, song.id),
        );
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildResults(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildResults(context);
}
