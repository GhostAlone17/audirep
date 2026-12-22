import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_handler.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

// El id no numérico evita que se intente leer la carátula (plugin nativo).
Song _song(String id) => Song(
      id: id,
      title: 'Título $id',
      artist: 'Artista',
      data: '/music/$id.mp3',
      durationMs: 200000,
      dateAdded: DateTime(2026),
    );

void main() {
  late AudiRepAudioHandler handler;

  setUp(() => handler = AudiRepAudioHandler());

  AudioPlayerState playing({
    String id = 'a',
    Duration position = Duration.zero,
    bool isPlaying = true,
    bool hasNext = true,
  }) =>
      AudioPlayerState(
        currentSong: _song(id),
        isPlaying: isPlaying,
        position: position,
        hasNext: hasNext,
      );

  test('publica la canción y el estado para la notificación', () {
    handler.publish(playing());

    expect(handler.mediaItem.value!.title, 'Título a');
    expect(handler.mediaItem.value!.duration, const Duration(seconds: 200));
    expect(handler.playbackState.value.playing, isTrue);
    expect(
      handler.playbackState.value.controls,
      contains(MediaControl.skipToNext),
    );
  });

  test('un tick normal de posición no vuelve a avisar al sistema', () {
    handler.publish(playing());
    final first = handler.playbackState.value;

    handler.publish(playing(position: const Duration(milliseconds: 250)));

    expect(identical(handler.playbackState.value, first), isTrue);
  });

  test('un salto en la canción sí se avisa', () {
    handler.publish(playing());
    handler.publish(playing(position: const Duration(seconds: 90)));

    expect(
      handler.playbackState.value.updatePosition,
      const Duration(seconds: 90),
    );
  });

  test('al pausar cambia el botón de la notificación', () {
    handler.publish(playing());
    handler.publish(playing(isPlaying: false));

    expect(handler.playbackState.value.playing, isFalse);
    expect(handler.playbackState.value.controls, contains(MediaControl.play));
  });

  test('en la última canción no hay botón de siguiente', () {
    handler.publish(playing(hasNext: false));

    expect(
      handler.playbackState.value.controls,
      isNot(contains(MediaControl.skipToNext)),
    );
  });

  test('al detener se cierra la notificación', () {
    handler.publish(playing());
    handler.publish(const AudioPlayerState());

    expect(handler.mediaItem.value, isNull);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
  });

  test('el corazón se rellena solo si la canción es favorita', () {
    final favorites = <String>{};
    handler.attach(
      _NoControls(),
      toggleFavorite: (id) async {},
      isFavorite: favorites.contains,
    );
    String? heart() =>
        handler.playbackState.value.controls.last.androidIcon;

    handler.publish(playing());
    expect(heart(), 'drawable/ic_stat_heart_outline');

    favorites.add('a');
    handler.refreshControls();
    expect(heart(), 'drawable/ic_stat_heart');
  });

  test('detenido cierra la notificación aunque conserve la canción', () {
    handler.publish(playing());
    handler.publish(playing(isPlaying: false).copyWith(isStopped: true));

    expect(handler.mediaItem.value, isNull);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
  });
}

class _NoControls implements PlaybackControls {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}
