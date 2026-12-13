import 'package:audi_rep/features/library/library_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LibraryScreen muestra la biblioteca', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LibraryScreen()),
    );
    expect(find.text('Biblioteca'), findsOneWidget);
  });
}
