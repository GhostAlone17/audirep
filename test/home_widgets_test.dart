import 'dart:math';

import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:audi_rep/features/player/play_queue.dart';
import 'package:audi_rep/features/widget/widget_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

List<Song> _songs(int n) => [
      for (var i = 0; i < n; i++)
        Song(
          id: '$i',
          title: 'Canción $i',
          artist: 'Artista',
          album: 'Álbum',
          data: '/music/$i.mp3',
          durationMs: 1000,
          dateAdded: DateTime(2026, 1, 1),
        ),
    ];

String _ids(List<Song> songs) => [for (final s in songs) s.id].join(',');

void main() {
  group('PlayQueue.upcoming', () {
    test('devuelve las próximas en orden de reproducción', () {
      final q = PlayQueue()..setSongs(_songs(5), 1);
      expect(_ids(q.upcoming(3)), '2,3,4');
      expect(_ids(q.upcoming(1)), '2');
    });

    test('al final de la lista sin repetición no devuelve nada', () {
      final q = PlayQueue()..setSongs(_songs(3), 2);
      expect(q.upcoming(3), isEmpty);
    });

    test('con repetir todo da la vuelta a la lista', () {
      final q = PlayQueue()
        ..setSongs(_songs(3), 2)
        ..repeat = RepeatSetting.all;
      // Tras la última siguen la 0 y la 1 (la actual no se lista dos veces).
      expect(_ids(q.upcoming(3)), '0,1');
    });

    test('respeta el orden aleatorio (barajado una sola vez)', () {
      final songs = _songs(10);
      final q = PlayQueue(random: Random(7))
        ..setSongs(songs, 0)
        ..setShuffle(true);
      final upcoming = q.upcoming(3);
      expect(upcoming, hasLength(3));
      // Ninguna es la actual y todas pertenecen a la lista, sin repetirse.
      expect(upcoming.map((s) => s.id), isNot(contains('0')));
      expect(upcoming.map((s) => s.id).toSet(), hasLength(3));
      expect(
        upcoming.every((s) => songs.any((x) => x.id == s.id)),
        isTrue,
      );
    });

    test('cola vacía o cuenta no positiva', () {
      expect(PlayQueue().upcoming(3), isEmpty);
      final q = PlayQueue()..setSongs(_songs(3), 0);
      expect(q.upcoming(0), isEmpty);
      expect(q.upcoming(-1), isEmpty);
    });
  });

  group('WidgetBridge.buildPayload', () {
    test('con canción lleva título, artista, estado y cola', () {
      final state = AudioPlayerState(
        isPlaying: true,
        position: const Duration(seconds: 30),
        duration: const Duration(minutes: 3),
        currentSong: _songs(1).first,
        hasNext: true,
      );
      final payload = WidgetBridge.buildPayload(
        state,
        _songs(2).skip(1).toList(),
      );

      expect(payload[WidgetBridge.kId], '0');
      expect(payload[WidgetBridge.kTitle], 'Canción 0');
      expect(payload[WidgetBridge.kArtist], 'Artista');
      expect(payload[WidgetBridge.kAlbum], 'Álbum');
      expect(payload[WidgetBridge.kPlaying], '1');
      expect(payload[WidgetBridge.kHasNext], '1');
      expect(payload[WidgetBridge.kPositionMs], '30000');
      expect(payload[WidgetBridge.kDurationMs], '180000');
      expect(payload[WidgetBridge.kQueueCount], '1');
      expect(payload[WidgetBridge.kQueue], contains('Canción 1'));
    });

    test('sin canción el payload queda vacío (estado vacío del widget)', () {
      final payload = WidgetBridge.buildPayload(
        const AudioPlayerState(),
        const [],
      );
      expect(payload, isEmpty);
      expect(payload.containsKey(WidgetBridge.kId), isFalse);
    });

    test('los datos de la cola son JSON con título y artista', () {
      final state = AudioPlayerState(currentSong: _songs(1).first);
      final payload = WidgetBridge.buildPayload(
        state,
        _songs(3).skip(1).toList(),
      );
      expect(payload[WidgetBridge.kQueue], '[{"t":"Canción 1","a":"Artista"},'
          '{"t":"Canción 2","a":"Artista"}]');
    });
  
    test('lleva aleatorio, favorito y el momento de la posición', () {
      final at = DateTime.fromMillisecondsSinceEpoch(1000);
      final payload = WidgetBridge.buildPayload(
        AudioPlayerState(currentSong: _songs(1).first, shuffle: true),
        const [],
        favorite: true,
        now: at,
      );
      expect(payload[WidgetBridge.kShuffle], '1');
      expect(payload[WidgetBridge.kFavorite], '1');
      expect(payload[WidgetBridge.kPositionAt], '1000');
    });
  });
}
