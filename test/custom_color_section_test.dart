import 'package:audi_rep/features/settings/custom_color_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('"Más ajustes" se despliega dentro de una lista sin romper',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: CustomColorSection()),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Más ajustes'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Restablecer'), findsOneWidget);
    expect(tester.getSize(find.byType(CustomColorSection)).height,
        lessThan(600));
  });
}
