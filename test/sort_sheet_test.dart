import 'package:audi_rep/core/widgets/choice_button.dart';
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

    // Título arranca ascendente: flecha hacia arriba.
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();

    expect(chosen.last, SortOrder.titleDesc);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
  });

  testWidgets('El criterio elegido queda marcado', (tester) async {
    await openSheet(tester, SortOrder.durationLong, (_) {});

    ChoiceButton buttonWith(String label) => tester.widget<ChoiceButton>(
      find.ancestor(of: find.text(label), matching: find.byType(ChoiceButton)),
    );

    expect(buttonWith('Duración').selected, isTrue);
    expect(buttonWith('Título').selected, isFalse);
  });
}
