import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/selection_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Song _song(String id) => Song(
      id: id,
      title: 'Canción $id',
      artist: 'Artista',
      data: '/music/$id.mp3',
      durationMs: 1000,
      dateAdded: DateTime(2026),
    );

void main() {
  test('Empieza vacía: no hay selección activa', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(selectionProvider), isEmpty);
    expect(container.read(selectionActiveProvider), isFalse);
  });

  test('start marca una sola canción y activa la barra', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(selectionProvider.notifier).start('1');

    expect(container.read(selectionProvider), {'1'});
    expect(container.read(selectionActiveProvider), isTrue);
  });

  test('toggle añade y quita, y al quedar vacía se cierra la selección', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(selectionProvider.notifier);

    notifier.start('1');
    notifier.toggle('2');
    expect(container.read(selectionProvider), {'1', '2'});

    notifier.toggle('1');
    expect(container.read(selectionProvider), {'2'});

    notifier.toggle('2');
    expect(container.read(selectionProvider), isEmpty);
    expect(container.read(selectionActiveProvider), isFalse);
  });

  test('El orden de selección es el de los toques (para mostrar el contador)',
      () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(selectionProvider.notifier);

    notifier.start('3');
    notifier.toggle('1');
    notifier.toggle('2');

    expect(container.read(selectionProvider).toList(), ['3', '1', '2']);
  });

  test('selectAll cubre toda la lista visible', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final songs = [_song('1'), _song('2'), _song('3')];

    container.read(selectionProvider.notifier).selectAll(songs);

    expect(container.read(selectionProvider), {'1', '2', '3'});
  });

  test('Las seleccionadas siguen el orden de toque y descartan las que ya no '
      'estén en la biblioteca', () {
    // La biblioteca real necesita el escáner del dispositivo: aquí se sustituye
    // por una lista fija para poder probar solo el filtrado.
    final container = ProviderContainer(
      overrides: [
        // La selección resuelve contra la lista SIN filtros: filtrar no debe
        // descartar lo que ya estaba seleccionado.
        unfilteredSongsProvider.overrideWithValue([
          _song('1'),
          _song('2'),
          _song('4'),
        ]),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(selectionProvider.notifier);

    notifier.start('9'); // ya no existe en la biblioteca
    notifier.toggle('2');
    notifier.toggle('1');
    notifier.toggle('4');

    expect(
      container.read(selectedSongsProvider).map((s) => s.id),
      ['2', '1', '4'], // '9' se descarta: no está en la biblioteca
    );
  });

  test('clear vacía la selección', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(selectionProvider.notifier);

    notifier.start('1');
    notifier.clear();

    expect(container.read(selectionProvider), isEmpty);
    expect(container.read(selectionActiveProvider), isFalse);
  });
}
