import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/widgets/choice_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  testWidgets('Muestra el texto y avisa de si está elegido', (tester) async {
    await pump(
      tester,
      const ChoiceButton(label: 'Claro', selected: true),
    );
    expect(find.text('Claro'), findsOneWidget);

    final semantics = tester.getSemantics(find.byType(ChoiceButton));
    expect(semantics.hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(semantics.hasFlag(SemanticsFlag.isButton), isTrue);
  });

  testWidgets('Tocar avisa con el callback', (tester) async {
    var taps = 0;
    await pump(
      tester,
      ChoiceButton(
        label: 'Oscuro',
        selected: false,
        onTap: () => taps++,
      ),
    );
    await tester.tap(find.byType(ChoiceButton));
    expect(taps, 1);
  });

  testWidgets('Sin callback queda deshabilitado', (tester) async {
    await pump(
      tester,
      const ChoiceButton(label: 'Sistema', selected: false),
    );
    final semantics = tester.getSemantics(find.byType(ChoiceButton));
    expect(semantics.hasFlag(SemanticsFlag.isEnabled), isFalse);
  });

  testWidgets('El elegido usa el primario de la paleta', (tester) async {
    await pump(
      tester,
      const ChoiceButton(label: 'Elegido', selected: true),
    );
    final container = tester.widget<Container>(
      find.ancestor(
        of: find.text('Elegido'),
        matching: find.byType(Container),
      ).first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, AppTheme.primary);
  });
}
