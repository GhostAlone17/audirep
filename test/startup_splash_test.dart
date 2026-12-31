import 'package:audi_rep/features/startup/splash_view.dart';
import 'package:audi_rep/features/startup/startup_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, ProviderContainer container) {
    return tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: StartupOverlay()),
      ),
    );
  }

  testWidgets('se cierra sola si la carga se traba', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await pump(tester, container);
    expect(find.text('AudiRep'), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(find.text('AudiRep'), findsNothing);
  });

  testWidgets('sin pantalla no corre el tiempo límite', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await pump(tester, container);

    container.read(startupPhaseProvider.notifier).state =
        StartupPhase.waitingForActivity;
    await tester.pump();
    await tester.pump(const Duration(minutes: 5));
    expect(find.text('AudiRep'), findsOneWidget);
  });
}
