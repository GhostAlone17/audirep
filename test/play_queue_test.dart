import 'dart:math';

import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/play_queue.dart';
import 'package:flutter_test/flutter_test.dart';

List<Song> _songs(int n) => [
      for (var i = 0; i < n; i++)
        Song(
          id: '$i',
          title: 'Canción $i',
          artist: 'Artista',
          data: '/music/$i.mp3',
          durationMs: 1000,
          dateAdded: DateTime(2026, 1, 1),
        ),
    ];

String _id(Song? s) => s?.id ?? 'null';

void main() {
  group('PlayQueue en orden', () {
    test('recorre la lista y termina en la última', () {
      final q = PlayQueue()..setSongs(_songs(3), 0);
      expect(_id(q.current), '0');
      expect(q.hasNext, isTrue);
      expect(_id(q.next()), '1');
      expect(_id(q.next()), '2');
      expect(q.hasNext, isFalse);
      expect(q.next(), isNull);
      expect(_id(q.current), '2'); // no se mueve al final
    });

    test('empieza en el índice elegido', () {
      final q = PlayQueue()..setSongs(_songs(5), 3);
      expect(_id(q.current), '3');
      expect(_id(q.previous()), '2');
    });

    test('previous en la primera devuelve null', () {
      final q = PlayQueue()..setSongs(_songs(3), 0);
      expect(q.previous(), isNull);
    });

    test('índice inválido no cambia nada', () {
      final q = PlayQueue()..setSongs(_songs(3), 9);
      expect(q.isEmpty, isTrue);
    });
  });

  group('PlayQueue repetir', () {
    test('repetir todo vuelve al principio', () {
      final q = PlayQueue()
        ..repeat = RepeatSetting.all
        ..setSongs(_songs(2), 1);
      expect(q.hasNext, isTrue);
      expect(_id(q.next()), '0');
      expect(_id(q.previous()), '1'); // y hacia atrás da la vuelta
    });

    test('repetir una devuelve la misma al terminar', () {
      final q = PlayQueue()
        ..repeat = RepeatSetting.one
        ..setSongs(_songs(3), 1);
      expect(_id(q.onCompleted()), '1');
      expect(_id(q.onCompleted()), '1');
      // "Siguiente" manual sí avanza.
      expect(_id(q.next()), '2');
    });

    test('al terminar sin repetir, la última devuelve null', () {
      final q = PlayQueue()..setSongs(_songs(2), 1);
      expect(q.onCompleted(), isNull);
    });
  });

  group('PlayQueue aleatorio', () {
    test('suena primero la elegida y luego todas, sin repetir', () {
      final q = PlayQueue(random: Random(7))
        ..setShuffle(true)
        ..setSongs(_songs(20), 5);
      final played = <String>[_id(q.current)];
      expect(played.first, '5');
      while (q.hasNext) {
        played.add(_id(q.next()));
      }
      expect(played, hasLength(20));
      expect(played.toSet(), hasLength(20));
    });

    test('activarlo a mitad no cambia la canción actual', () {
      final q = PlayQueue(random: Random(3))..setSongs(_songs(10), 4);
      expect(_id(q.current), '4');
      q.setShuffle(true);
      expect(_id(q.current), '4');
      expect(q.currentIndex, 4);
      q.setShuffle(false);
      expect(_id(q.current), '4');
      expect(_id(q.next()), '5'); // vuelve al orden normal
    });

    test('repetir todo + aleatorio: nueva vuelta sin repetir la última', () {
      for (var seed = 0; seed < 30; seed++) {
        final q = PlayQueue(random: Random(seed))
          ..repeat = RepeatSetting.all
          ..setShuffle(true)
          ..setSongs(_songs(6), 0);
        String last = _id(q.current);
        for (var i = 0; i < 5; i++) {
          last = _id(q.next());
        }
        final firstOfNextLap = _id(q.next());
        expect(firstOfNextLap == last, isFalse);
      }
    });

    test('con una sola canción y repetir todo no se rompe', () {
      final q = PlayQueue()
        ..repeat = RepeatSetting.all
        ..setShuffle(true)
        ..setSongs(_songs(1), 0);
      expect(_id(q.next()), '0');
    });
  });

  test('clear deja la cola vacía', () {
    final q = PlayQueue()..setSongs(_songs(3), 1);
    q.clear();
    expect(q.isEmpty, isTrue);
    expect(q.current, isNull);
    expect(q.next(), isNull);
  });
}
