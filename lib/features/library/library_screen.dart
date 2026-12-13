import 'package:audi_rep/core/permissions/permissions_service.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/equalizer/equalizer_screen.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/settings/settings_screen.dart';
import 'package:audi_rep/features/visualizer/visualizer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla principal de la biblioteca con pestañas y datos reales de Drift.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final permissions = ref.read(permissionsServiceProvider);
      final granted = await permissions.requestAudioStoragePermission(context);
      if (granted) {
        await ref.read(libraryProvider.notifier).loadFromDatabase();
      }
    });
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
      appBar: AppBar(
        title: const Text('Biblioteca'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: _LibrarySearchDelegate(songs),
              );
            },
          ),
          if (isScanning)
            const Padding(
              padding: EdgeInsets.all(8),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Canciones'),
            Tab(text: 'Álbumes'),
            Tab(text: 'Artistas'),
          ],
        ),
      ),
      body: _buildBody(songs, isScanning, error),
      bottomNavigationBar: BottomNavigationBar(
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
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music),
            label: 'Biblioteca',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.equalizer),
            label: 'Ecualizador',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.wave_panorama),
            label: 'Ondas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Ajustes',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            ref.read(libraryProvider.notifier).rescanDevice(),
        label: const Text('Escanear'),
        icon: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildBody(List<Song> songs, bool isScanning, String? error) {
    if (error != null && error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(libraryProvider.notifier).rescanDevice(),
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar escaneo'),
            ),
          ],
        ),
      );
    }

    if (songs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_off, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No se encontraron canciones', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 8),
            Text('Toca "Escanear" para analizar el dispositivo', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: [
        // Canciones
        _SongsTab(songs: songs),
        // Álbumes
        _AlbumsTab(songs: songs),
        // Artistas
        _ArtistsTab(songs: songs),
      ],
    );
  }
}

/// Pestaña de canciones.
class _SongsTab extends ConsumerWidget {
  final List<Song> songs;
  const _SongsTab({required this.songs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return ListTile(
          leading: AlbumArtWidget(audioId: int.parse(song.id), size: 50),
          title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.play_circle_outline),
          onTap: () {
            ref.read(audioPlayerServiceProvider.notifier).playSongFromQueue(songs, index);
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

/// Pestaña de álbumes.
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

    return ListView.builder(
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final albumName = albums.keys.elementAt(index);
        final albumSongs = albums[albumName]!;
        final firstSong = albumSongs.first;

        return ListTile(
          leading: AlbumArtWidget(audioId: int.parse(firstSong.id), size: 50),
          title: Text(albumName),
          subtitle: Text('${albumSongs.length} canciones'),
          trailing: const Icon(Icons.play_circle_outline),
          onTap: () {
            ref.read(audioPlayerServiceProvider.notifier).playSongFromQueue(albumSongs, 0);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: firstSong),
              ),
            );
          },
        );
      },
    );
  }
}

/// Pestaña de artistas.
class _ArtistsTab extends ConsumerWidget {
  final List<Song> songs;
  const _ArtistsTab({required this.songs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artists = <String, List<Song>>{};
    for (final s in songs) {
      final artist = s.artist;
      artists.putIfAbsent(artist, () => []).add(s);
    }

    return ListView.builder(
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artistName = artists.keys.elementAt(index);
        final artistSongs = artists[artistName]!;

        return ListTile(
          leading: const CircleAvatar(
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text(artistName),
          subtitle: Text('${artistSongs.length} canciones'),
          trailing: const Icon(Icons.play_circle_outline),
          onTap: () {
            ref.read(audioPlayerServiceProvider.notifier).playSongFromQueue(artistSongs, 0);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VisualizerScreen(song: artistSongs.first),
              ),
            );
          },
        );
      },
    );
  }
}

/// Delegate de búsqueda simple.
class _LibrarySearchDelegate extends SearchDelegate<String> {
  final List<Song> allSongs;

  _LibrarySearchDelegate(this.allSongs);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, ''));
  }

  @override
  Widget buildResults(BuildContext context) {
    final results = allSongs
        .where((s) =>
            s.title.toLowerCase().contains(query.toLowerCase()) ||
            s.artist.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final song = results[index];
        return ListTile(
          title: Text(song.title),
          subtitle: Text(song.artist),
          onTap: () => close(context, song.id),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final results = allSongs
        .where((s) =>
            s.title.toLowerCase().contains(query.toLowerCase()) ||
            s.artist.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final song = results[index];
        return ListTile(
          title: Text(song.title),
          subtitle: Text(song.artist),
          onTap: () => close(context, song.id),
        );
      },
    );
  }
}
