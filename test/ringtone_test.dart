import 'package:audi_rep/core/files/ringtone.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/widgets/ringtone_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el tramo nunca se sale de la canción', () {
    expect(fitRingtoneRange(0, 25, 200), (start: 0, length: 25));
    expect(fitRingtoneRange(190, 25, 200), (start: 175, length: 25));
    expect(fitRingtoneRange(-3, 90, 200), (start: 0, length: 40));
    expect(fitRingtoneRange(10, 25, 12), (start: 0, length: 12));
    expect(fitRingtoneRange(0, 25, 0), (start: 0, length: 0));
  });

  test('extensión del archivo', () {
    expect(fileExtension('/a/b.c/tema.final.mp3'), 'MP3');
    expect(fileExtension('/a/b.c/tema'), '');
    expect(fileExtension('tema.m4a'), 'M4A');
  });

  testWidgets('la hoja abre con 25 s y permite mover el inicio',
      (tester) async {
    final song = Song(
      id: '1',
      title: 'Prueba',
      artist: 'Artista',
      data: '/music/prueba.mp3',
      durationMs: 180000,
      dateAdded: DateTime(2026),
    );
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(home: Scaffold(body: RingtoneSheet(song: song))),
    ));

    expect(find.text('0:00 – 0:25'), findsOneWidget);
    await tester.tap(find.byTooltip('Inicio: un segundo más'));
    await tester.pump();
    expect(find.text('0:01 – 0:26'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
