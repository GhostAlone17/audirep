import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LibraryState {
  final List<Song> songs;
  final bool isScanning;
  final String? error;

  const LibraryState({
    this.songs = const [],
    this.isScanning = false,
    this.error,
  });

  LibraryState copyWith({
    List<Song>? songs,
    bool? isScanning,
    String? error,
  }) {
    return LibraryState(
      songs: songs ?? this.songs,
      isScanning: isScanning ?? this.isScanning,
      error: error ?? this.error,
    );
  }
}

class LibraryNotifier extends StateNotifier<LibraryState> {
  final AudioScannerService _scanner;

  LibraryNotifier(this._scanner) : super(const LibraryState());

  Future<void> loadFromDatabase() async {
    state = state.copyWith(isScanning: true, error: null);
    try {
      final songs = await _scanner.scanIncremental();
      state = state.copyWith(songs: songs, isScanning: false);
    } catch (e) {
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }

  Future<void> rescanDevice() async {
    state = state.copyWith(isScanning: true, error: null);
    try {
      final songs = await _scanner.scanFullLibrary();
      state = state.copyWith(songs: songs, isScanning: false);
    } catch (e) {
      state = state.copyWith(isScanning: false, error: e.toString());
    }
  }
}

final libraryProvider =
    StateNotifierProvider<LibraryNotifier, LibraryState>((ref) {
  final scanner = ref.watch(audioScannerServiceProvider);
  return LibraryNotifier(scanner);
});

final librarySongsProvider = Provider<List<Song>>((ref) {
  return ref.watch(libraryProvider).songs;
});

final libraryScanningProvider = Provider<bool>((ref) {
  return ref.watch(libraryProvider).isScanning;
});
