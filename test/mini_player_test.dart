import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Servicio con estado fijo. El AudioPlayer real es diferido, así que crear
/// este servicio no toca ningún plugin nativo.
class _FakePlayer extends AudioPlayerService {
  _FakePlayer(AudioPlayerState initial) {
    state = initial;
  }
}

Song _song() => Song(
      id: '1',
      title: 'Canción de prueba',
      artist: 'Artista de prueba',
      data: '/tmp/x.mp3',
      durationMs: 180000,
      dateAdded: DateTime(2026, 1, 1),
    );

Widget _app(AudioPlayerState state) {
  return ProviderScope(
    overrides: [
      audioPlayerServiceProvider.overrideWith((ref) => _FakePlayer(state)),
    ],
    child: const MaterialApp(
      home: Scaffold(bottomNavigationBar: MiniPlayer()),
    ),
  );
}

void main() {
  testWidgets('MiniPlayer no se muestra sin canción', (tester) async {
    await tester.pumpWidget(_app(const AudioPlayerState()));
    expect(find.byType(InkWell), findsNothing);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('MiniPlayer muestra título, artista y pausa', (tester) async {
    await tester.pumpWidget(
      _app(AudioPlayerState(currentSong: _song(), isPlaying: true)),
    );
    expect(find.text('Canción de prueba'), findsOneWidget);
    expect(find.text('Artista de prueba'), findsOneWidget);
    expect(find.byTooltip('Pausar'), findsOneWidget);
  });

  testWidgets('MiniPlayer: "Siguiente" deshabilitado sin siguiente',
      (tester) async {
    await tester.pumpWidget(
      _app(AudioPlayerState(currentSong: _song(), hasNext: false)),
    );
    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.skip_next_rounded),
    );
    expect(next.onPressed, isNull);
  });
}
