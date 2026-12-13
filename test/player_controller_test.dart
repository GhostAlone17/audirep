import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/player_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final song1 = Song(
    id: '1',
    title: 'Uno',
    artist: 'Artista',
    data: 'assets/audio/1.mp3',
    durationMs: 100,
    dateAdded: DateTime(2026),
  );
  final song2 = Song(
    id: '2',
    title: 'Dos',
    artist: 'Artista',
    data: 'assets/audio/2.mp3',
    durationMs: 200,
    dateAdded: DateTime(2026),
  );

  test('setQueue establece la canción actual y reproduce', () {
    final controller = PlayerController();
    controller.setQueue([song1, song2], startIndex: 0);
    expect(controller.state.currentSong, song1);
    expect(controller.state.isPlaying, true);
    expect(controller.state.currentIndex, 0);
  });

  test('next avanza en modo order', () {
    final controller = PlayerController();
    controller.setQueue([song1, song2], startIndex: 0);
    controller.next();
    expect(controller.state.currentSong, song2);
    expect(controller.state.currentIndex, 1);
  });

  test('next en repeatAll vuelve al principio', () {
    final controller = PlayerController();
    controller.setQueue([song1, song2], startIndex: 1);
    controller.setMode(PlaybackMode.repeatAll);
    controller.next();
    expect(controller.state.currentSong, song1);
    expect(controller.state.currentIndex, 0);
  });

  test('previous retrocede', () {
    final controller = PlayerController();
    controller.setQueue([song1, song2], startIndex: 1);
    controller.previous();
    expect(controller.state.currentSong, song1);
  });

  test('togglePlayback cambia el estado', () {
    final controller = PlayerController();
    controller.togglePlayback();
    expect(controller.state.isPlaying, true);
    controller.togglePlayback();
    expect(controller.state.isPlaying, false);
  });
}
