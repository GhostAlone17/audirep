import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selección múltiple de canciones.
///
/// Un `Set<String>` conserva el orden de inserción (Dart usa `LinkedHashSet`),
/// así que los ids quedan en el orden en que el usuario los fue tocando.
/// La selección está activa mientras tenga al menos un id.
class SelectionNotifier extends StateNotifier<Set<String>> {
  SelectionNotifier() : super(const {});

  /// La selección se limpia al cerrar la pantalla o al terminar una acción.
  bool get isActive => state.isNotEmpty;

  /// Empieza la selección con una sola canción (primer mantenimiento largo).
  void start(String id) => state = {id};

  /// Alterna una canción; si con esto queda vacía, la selección se cierra.
  void toggle(String id) {
    final next = Set<String>.of(state);
    if (!next.remove(id)) next.add(id);
    state = next;
  }

  /// Selecciona toda la lista visible (botón "todo").
  void selectAll(Iterable<Song> songs) {
    state = {for (final s in songs) s.id};
  }

  void clear() => state = const {};
}

final selectionProvider =
    StateNotifierProvider<SelectionNotifier, Set<String>>((ref) {
  return SelectionNotifier();
});

/// true cuando hay selección activa (la barra de acciones se muestra).
final selectionActiveProvider = Provider<bool>((ref) {
  return ref.watch(selectionProvider).isNotEmpty;
});

/// Las canciones seleccionadas, en el orden en que se tocaron. Las que ya no
/// estén en la biblioteca (borradas u ocultas) se ignoran.
final selectedSongsProvider = Provider<List<Song>>((ref) {
  final ids = ref.watch(selectionProvider);
  if (ids.isEmpty) return const [];
  final byId = {for (final s in ref.watch(unfilteredSongsProvider)) s.id: s};
  return [for (final id in ids) if (byId[id] != null) byId[id]!];
});
