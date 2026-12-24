import 'package:audi_rep/features/library/song_sort.dart';
import 'package:audi_rep/features/library/sort_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openSheet(
    WidgetTester tester,
    SortOrder current,
    void Function(SortOrder) onSelected,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showSortSheet(
                  context,
                  current: current,
                  onSelected: onSelected,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('Las cuatro opciones se ven completas (sin cortarse)', (
    tester,
  ) async {
    await openSheet(tester, SortOrder.titleAsc, (_) {});

    expect(find.text('Ordenar por'), findsOneWidget);

    // Todas deben estar a la vista y ser tocables: el bug era que "Duración"
    // quedaba por debajo del borde de la hoja y no se alcanzaba.
    for (final label in const [
      'Título',
      'Artista',
      'Fecha del archivo',
      'Duración',
    ]) {
      expect(
        find.text(label).hitTestable(),
        findsOneWidget,
        reason: '"$label" no está visible/tocable (hoja cortada)',
      );
    }
  });

  testWidgets('Tocar una opción avisa al llamador con ese orden', (tester) async {
    final chosen = <SortOrder>[];
    await openSheet(tester, SortOrder.titleAsc, chosen.add);

    await tester.tap(find.text('Duración'));
    await tester.pumpAndSettle();
    expect(chosen.last, SortOrder.durationShort);

    await tester.tap(find.text('Artista'));
    await tester.pumpAndSettle();
    expect(chosen.last, SortOrder.artistAsc);
  });

  testWidgets('El botón de dirección invierte el orden actual', (tester) async {
    final chosen = <SortOrder>[];
    await openSheet(tester, SortOrder.titleAsc, chosen.add);

    await tester.tap(find.text('Descendente'));
    await tester.pumpAndSettle();
    expect(chosen.last, SortOrder.titleDesc);

    await tester.tap(find.text('Ascendente'));
    await tester.pumpAndSettle();
    expect(chosen.last, SortOrder.titleAsc);
  });

  testWidgets('El criterio elegido queda marcado', (tester) async {
    await openSheet(tester, SortOrder.durationLong, (_) {});

    SortOptionTile tileWith(String label) => tester.widget<SortOptionTile>(
      find.ancestor(of: find.text(label), matching: find.byType(SortOptionTile)),
    );

    expect(tileWith('Duración').selected, isTrue);
    expect(tileWith('Título').selected, isFalse);
  });
}
