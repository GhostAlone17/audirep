import 'package:audi_rep/features/library/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LibraryScreen muestra la biblioteca', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pump();
    // "Biblioteca" aparece en header y bottom nav
    expect(find.text('Biblioteca'), findsWidgets);
  });
}
