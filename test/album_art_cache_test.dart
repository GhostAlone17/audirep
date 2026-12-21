import 'dart:convert';

import 'package:audi_rep/data/local/album_art_service.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final service = AlbumArtService.instance;
  final small = base64Decode('AQ==');
  final big = base64Decode('Ag==');

  setUp(service.clearCache);

  test('peek da el tamaño exacto o el mayor de la misma canción', () {
    expect(service.peek(1, 400), isNull);
    service.prime(1, 200, small);
    service.prime(1, 1200, big);
    service.prime(11, 1200, small);
    expect(service.peek(1, 200), same(small));
    expect(service.peek(1, 400), same(big));
    expect(service.peek(2, 400), isNull);
  });

  testWidgets('Una carátula ya cargada se pinta en el primer fotograma',
      (tester) async {
    service.prime(
        7,
        200,
        base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJ'
            'AAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: AlbumArtWidget(audioId: 7, size: 50)),
    ));
    // Sin pump extra: antes aquí salía el degradado con la nota musical.
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.music_note_rounded), findsNothing);
  });
}
