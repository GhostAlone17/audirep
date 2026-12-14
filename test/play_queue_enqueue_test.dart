import 'dart:math';

import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/play_queue.dart';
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
  test('enqueue con la cola vacía arranca por la primera agregada', () {
    final queue = PlayQueue(random: Random(1));
    final added = queue.enqueue([_song('a'), _song('b')]);

    expect(added, 2);
    expect(queue.current?.id, 'a');
    expect(queue.songs.map((s) => s.id), ['a', 'b']);
  });

  test('enqueue con lista vacía no cambia la cola', () {
    final queue = PlayQueue(random: Random(1));
    queue.setSongs([_song('a')], 0);

    expect(queue.enqueue(const []), 0);
    expect(queue.current?.id, 'a');
    expect(queue.length, 1);
  });

  test('enqueue agrega al FINAL sin tocar lo que suena ahora', () {
    final queue = PlayQueue(random: Random(1));
    queue.setSongs([_song('a'), _song('b')], 0);

    final added = queue.enqueue([_song('c'), _song('d')]);

    expect(added, 2);
    expect(queue.current?.id, 'a'); // sigue sonando la misma
    expect(queue.songs.map((s) => s.id), ['a', 'b', 'c', 'd']);
    expect(queue.length, 4);
  });

  test('enqueue respeta el orden ya barajado (no reordena lo existente)', () {
    final queue = PlayQueue(random: Random(7));
    queue.setSongs([_song('a'), _song('b'), _song('c')], 0);
    queue.setShuffle(true);
    final before = List<String>.of(queue.songs.map((s) => s.id));
    final currentId = queue.current?.id;

    queue.enqueue([_song('d')]);

    expect(queue.songs.map((s) => s.id), [...before, 'd']);
    expect(queue.current?.id, currentId);
  });

  test('tras agregar, "siguiente" recorre lo nuevo y termina al final', () {
    final queue = PlayQueue(random: Random(1));
    queue.setSongs([_song('a')], 0);
    queue.enqueue([_song('b'), _song('c')]);

    expect(queue.next()?.id, 'b');
    expect(queue.next()?.id, 'c');
    expect(queue.next(), isNull); // sin repetición: se acabó
    expect(queue.hasNext, isFalse);
  });
}
