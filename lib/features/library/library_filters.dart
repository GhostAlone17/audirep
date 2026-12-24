import 'dart:async';
import 'dart:convert';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/folder_groups.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qué se deja fuera de la biblioteca. No borra ni modifica archivos, y no
/// afecta a favoritos ni a playlists: ahí las canciones se agregaron a mano.
class LibraryFilters {
  /// Oculta lo que dure esto o menos. 0 = desactivado.
  final int minSeconds;

  /// Rutas de carpeta excluidas (sin incluir sus subcarpetas).
  final Set<String> excludedFolders;

  const LibraryFilters({
    this.minSeconds = 0,
    this.excludedFolders = const {},
  });

  static const List<int> durationOptions = [0, 10, 15, 20, 30, 60];

  bool get isActive => minSeconds > 0 || excludedFolders.isNotEmpty;

  bool allows(Song song) {
    // Duración 0 = desconocida: no se oculta por eso.
    if (minSeconds > 0 &&
        song.durationMs > 0 &&
        song.durationMs <= minSeconds * 1000) {
      return false;
    }
    return !excludedFolders.contains(parentFolder(song.data));
  }

  LibraryFilters copyWith({int? minSeconds, Set<String>? excludedFolders}) {
    return LibraryFilters(
      minSeconds: minSeconds ?? this.minSeconds,
      excludedFolders: excludedFolders ?? this.excludedFolders,
    );
  }
}

/// Devuelve la MISMA lista si no hay filtros, para no reconstruir la UI.
List<Song> applyFilters(List<Song> songs, LibraryFilters filters) {
  if (!filters.isActive) return songs;
  return [
    for (final s in songs)
      if (filters.allows(s)) s
  ];
}

class LibraryFiltersNotifier extends StateNotifier<LibraryFilters> {
  LibraryFiltersNotifier(this._prefs) : super(const LibraryFilters()) {
    unawaited(_load());
  }

  static const String minSecondsKey = 'library.minSeconds';
  static const String foldersKey = 'library.excludedFolders';

  final AppPreferences _prefs;
  bool _touchedDuration = false;
  bool _touchedFolders = false;

  Future<void> _load() async {
    final seconds = int.tryParse(await _prefs.getString(minSecondsKey) ?? '');
    final raw = await _prefs.getString(foldersKey);
    if (!mounted) return;
    Set<String>? folders;
    try {
      if (raw != null) folders = (jsonDecode(raw) as List).cast<String>().toSet();
    } catch (_) {
      // Preferencia corrupta: se ignora.
    }
    state = state.copyWith(
      minSeconds: _touchedDuration ? null : seconds,
      excludedFolders: _touchedFolders ? null : folders,
    );
  }

  Future<void> setMinSeconds(int seconds) async {
    _touchedDuration = true;
    state = state.copyWith(minSeconds: seconds);
    await _prefs.setString(minSecondsKey, '$seconds');
  }

  Future<void> setFolderExcluded(String path, bool excluded) async {
    _touchedFolders = true;
    final next = Set<String>.of(state.excludedFolders);
    excluded ? next.add(path) : next.remove(path);
    state = state.copyWith(excludedFolders: next);
    await _prefs.setString(foldersKey, jsonEncode(next.toList()));
  }
}

final libraryFiltersProvider =
    StateNotifierProvider<LibraryFiltersNotifier, LibraryFilters>((ref) {
  return LibraryFiltersNotifier(ref.read(appPreferencesProvider));
});
