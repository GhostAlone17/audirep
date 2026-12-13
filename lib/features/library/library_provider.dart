import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/data/scanner/interfaces/song_repository.dart';
import 'package:audi_rep/domain/entities/song.dart';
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
      final songs = await _scanner.scanIncremental();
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

  Future<void> rescanDevice() async {
    state = state.copyWith(isScanning: true, error: null);
    try {
      final songs = await _scanner.scanFullLibrary();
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

  Future<void> search(String query, {String? field}) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(searchResults: const []);
      return;
    }
    final results = await _repo.searchSongsFiltered(query: query, field: field);
    state = state.copyWith(searchResults: results);
  }

  Future<void> searchWithFilters({
    String? query,
    String? field,
    bool? favoriteOnly,
    int? minDurationMs,
    int? maxDurationMs,
  }) async {
    final results = await _repo.searchSongsFiltered(
      query: query,
      field: field,
      favoriteOnly: favoriteOnly,
      minDurationMs: minDurationMs,
      maxDurationMs: maxDurationMs,
    );
    state = state.copyWith(searchResults: results);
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

final librarySongsProvider = Provider<List<Song>>((ref) {
  return ref.watch(libraryProvider).songs;
});

final libraryScanningProvider = Provider<bool>((ref) {
  return ref.watch(libraryProvider).isScanning;
});

final favoritesProvider = Provider<List<Song>>((ref) {
  return ref.watch(libraryProvider).favorites;
});

final searchResultsProvider = Provider<List<Song>>((ref) {
  return ref.watch(libraryProvider).searchResults;
});
