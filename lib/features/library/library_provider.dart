import 'package:audi_rep/core/search/song_search.dart';
import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/folder_groups.dart';
import 'package:audi_rep/features/library/library_filters.dart';
import 'package:audi_rep/features/library/hidden_songs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LibraryState {
  final List<Song> songs;
  final bool isScanning;
  final String? error;
  final List<Song> favorites;
  final List<Song> searchResults;

  const LibraryState({
    this.songs = const [],
    this.isScanning = false,
    this.error,
    this.favorites = const [],
    this.searchResults = const [],
  });

  LibraryState copyWith({
    List<Song>? songs,
    bool? isScanning,
    String? error,
    List<Song>? favorites,
    List<Song>? searchResults,
  }) {
    return LibraryState(
      songs: songs ?? this.songs,
      isScanning: isScanning ?? this.isScanning,
      error: error,
      favorites: favorites ?? this.favorites,
      searchResults: searchResults ?? this.searchResults,
    );
  }
}

class LibraryNotifier extends StateNotifier<LibraryState> {
  final AudioScannerService _scanner;
  final SongRepository _repo;

  LibraryNotifier(this._scanner, this._repo)
      : super(const LibraryState());

  Future<void> loadFromDatabase() async {
    state = state.copyWith(isScanning: true, error: null);
    try {
      // Solo lectura de la BD local: muestra la lista al instante.
      final songs = await _repo.getAllSongs();
      final favorites = await _repo.getFavoriteSongs();
      state = state.copyWith(
        songs: songs,
        favorites: favorites,
        isScanning: false,
      );
    } catch (e) {
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }

  /// Sincroniza con el MediaStore. Por defecto es incremental (rápido);
  /// con [full] = true reprocesa todos los archivos.
  Future<void> rescanDevice({bool full = false}) async {
    state = state.copyWith(isScanning: true, error: null);
    try {
      final songs = full
          ? await _scanner.scanFullLibrary()
          : await _scanner.scanIncremental();
      final favorites = await _repo.getFavoriteSongs();
      state = state.copyWith(
        songs: songs,
        favorites: favorites,
        isScanning: false,
      );
    } catch (e) {
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }

  Future<void> toggleFavorite(String songId) async {
    await _repo.toggleFavorite(songId);
    final favorites = await _repo.getFavoriteSongs();
    state = state.copyWith(favorites: favorites);
  }

  /// Busca sobre las canciones que YA están en memoria. Antes cada consulta
  /// releía toda la base de datos y reconstruía cada `Song` (con su texto
  /// normalizado): con miles de canciones eso trababa al escribir.
  Future<void> search(String query, {String? field}) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(searchResults: const []);
      return;
    }
    final pool = await _searchPool();
    state = state.copyWith(
      searchResults: searchByRelevance(pool, query, field: field),
    );
  }

  Future<void> searchWithFilters({
    String? query,
    String? field,
    bool? favoriteOnly,
    int? minDurationMs,
    int? maxDurationMs,
  }) async {
    Iterable<Song> pool = await _searchPool();
    if (favoriteOnly == true) {
      final favoriteIds = state.favorites.map((s) => s.id).toSet();
      pool = pool.where((s) => favoriteIds.contains(s.id));
    }
    if (minDurationMs != null) {
      pool = pool.where((s) => s.durationMs >= minDurationMs);
    }
    if (maxDurationMs != null) {
      pool = pool.where((s) => s.durationMs <= maxDurationMs);
    }

    final filtered = pool.toList();
    final text = query ?? '';
    state = state.copyWith(
      searchResults: text.trim().isEmpty
          ? filtered
          : searchByRelevance(filtered, text, field: field),
    );
  }

  /// Canciones en memoria; si aún no se cargaron, las lee de la base de datos.
  Future<List<Song>> _searchPool() async {
    if (state.songs.isNotEmpty) return state.songs;
    return _repo.getAllSongs();
  }

  Future<void> incrementPlayCount(String songId) async {
    await _repo.incrementPlayCount(songId);
  }

  Future<List<Song>> getMostPlayed({int limit = 20}) =>
      _repo.getMostPlayed(limit: limit);

  Future<List<Song>> getRecentlyAdded({int limit = 20}) =>
      _repo.getRecentlyAdded(limit: limit);
}

final libraryProvider =
    StateNotifierProvider<LibraryNotifier, LibraryState>((ref) {
  final scanner = ref.watch(audioScannerServiceProvider);
  final repo = ref.watch(songRepositoryProvider);
  return LibraryNotifier(scanner, repo);
});

/// Todo menos lo quitado a mano, SIN los filtros de duración ni carpetas.
final unfilteredSongsProvider = Provider<List<Song>>((ref) {
  return filterHidden(
    ref.watch(libraryProvider).songs,
    ref.watch(hiddenSongsProvider),
  );
});

/// Lo que se ve en la biblioteca, álbumes, artistas y carpetas.
final librarySongsProvider = Provider<List<Song>>((ref) {
  return applyFilters(
    ref.watch(unfilteredSongsProvider),
    ref.watch(libraryFiltersProvider),
  );
});

final libraryScanningProvider = Provider<bool>((ref) {
  return ref.watch(libraryProvider).isScanning;
});

final favoritesProvider = Provider<List<Song>>((ref) {
  return filterHidden(
    ref.watch(libraryProvider).favorites,
    ref.watch(hiddenSongsProvider),
  );
});

/// Ids de favoritos como Set: consulta O(1) por canción en vez de recorrer
/// la lista completa en cada fila.
final favoriteIdsProvider = Provider<Set<String>>((ref) {
  return ref.watch(favoritesProvider).map((s) => s.id).toSet();
});

/// Álbumes y artistas agrupados y ordenados UNA vez por cambio de biblioteca
/// (antes se reagrupaba toda la lista en cada rebuild de la pestaña).
List<MapEntry<String, List<Song>>> _groupSongs(
  List<Song> songs,
  String Function(Song) keyOf,
) {
  final map = <String, List<Song>>{};
  for (final s in songs) {
    map.putIfAbsent(keyOf(s), () => []).add(s);
  }
  final entries = map.entries.toList()
    ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
  return entries;
}

final albumGroupsProvider = Provider<List<MapEntry<String, List<Song>>>>((ref) {
  return _groupSongs(
    ref.watch(librarySongsProvider),
    (s) => s.album ?? 'Sin álbum',
  );
});

final artistGroupsProvider =
    Provider<List<MapEntry<String, List<Song>>>>((ref) {
  return _groupSongs(ref.watch(librarySongsProvider), (s) => s.artist);
});

/// Agregadas recientemente: por fecha en que el archivo llegó al dispositivo
/// (no la del escaneo), las más nuevas primero.
const int recentSongsLimit = 100;

final recentSongsProvider = Provider<List<Song>>((ref) {
  final songs = [...ref.watch(librarySongsProvider)]
    ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
  return songs.length > recentSongsLimit
      ? songs.sublist(0, recentSongsLimit)
      : songs;
});

/// Carpetas con sus canciones, agrupadas una vez por cambio de biblioteca.
final folderGroupsProvider = Provider<List<FolderGroup>>((ref) {
  return groupSongsByFolder(ref.watch(librarySongsProvider));
});

final searchResultsProvider = Provider<List<Song>>((ref) {
  return applyFilters(
    filterHidden(
      ref.watch(libraryProvider).searchResults,
      ref.watch(hiddenSongsProvider),
    ),
    ref.watch(libraryFiltersProvider),
  );
});
