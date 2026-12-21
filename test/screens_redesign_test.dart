import 'package:audi_rep/features/equalizer/equalizer_screen.dart';
import 'package:audi_rep/features/settings/settings_screen.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bombeo de las pantallas rediseñadas (Ajustes Variante A y Ecualizador
/// Variante A Estudio): comprueban que construyen sin excepciones ni
/// desbordes y que la estructura del boceto está completa.
void main() {
  testWidgets('Ajustes muestra las secciones de la Variante A', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pump();

    // Secciones visibles en la primera pantalla.
    for (final section in [
      'Apariencia',
      'Reproducción',
    ]) {
      expect(find.text(section), findsOneWidget, reason: section);
    }

    // Apariencia: segmentado de Modo en tercios + franja de color.
    expect(find.text('Modo'), findsOneWidget);
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Oscuro'), findsOneWidget);
    expect(find.text('Sistema'), findsOneWidget);
    expect(find.text('Color'), findsOneWidget);
    expect(find.textContaining('desliza para ver todas'), findsOneWidget);

    // Visualizador: dos tarjetas separadas (ediciones de la variante A).
    // El ListView construye de forma perezosa: hay que bajar hasta la tarjeta
    // para que su subárbol  se monte.
    await tester.scrollUntilVisible(
      find.text('Estilo de ondas'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    // El título de la sección queda justo encima del viewport: está montado
    // (dentro del cacheExtent) pero los finders lo consideran offstage.
    expect(find.text('Visualizador', skipOffstage: false), findsOneWidget);
    expect(find.text('Estilo de ondas'), findsOneWidget);
    expect(find.text('Cómo se dibujan las ondas al reproducir'), findsOneWidget);

    // Fila compacta que abre la hoja con los dos grupos.
    final row = find.text(visualizerStyleNames.first);
    expect(row, findsOneWidget);
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('REACTIVAS'), findsOneWidget);
    expect(find.text('DESCANSO'), findsOneWidget);
    for (final name in visualizerStyleNames) {
      expect(find.text(name), findsWidgets, reason: name);
    }
    Navigator.of(tester.element(find.text('DESCANSO'))).pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Segunda tarjeta: orientación de pantalla completa.
    await tester.scrollUntilVisible(
      find.text('Pantalla completa'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Pantalla completa'), findsOneWidget);
    expect(find.text('Se aplica al entrar en pantalla completa'), findsOneWidget);
    expect(find.text('Automático'), findsOneWidget);
    expect(find.text('Vertical'), findsOneWidget);
    expect(find.text('Horizontal'), findsOneWidget);

    // Final del ListView: el scroll queda limitado por el fondo, así que las
    // dos últimas secciones (temporizador y acerca de) caben en pantalla.
    await tester.scrollUntilVisible(
      find.text('Acerca de'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    // 'Temporizador de sueño' es título de sección y, con el temporizador
    // apagado, también el título del tile de estado.
    expect(find.text('Temporizador de sueño'), findsWidgets);
    expect(find.text('Apagado'), findsOneWidget);
    expect(find.text('Cambiar duración'), findsOneWidget);
    expect(find.text('5, 10, 15, 20, 30, 45, 60 o 90 min'), findsOneWidget);
    expect(find.text('Acerca de'), findsOneWidget);
    expect(find.text('AudiRep'), findsOneWidget);
    expect(find.text('Política de privacidad'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Ecualizador muestra la tarjeta Estudio', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: EqualizerScreen()),
      ),
    );
    await tester.pump();

    // Curva + faders con Hz y valor dB encima.
    for (final hz in ['60 Hz', '230 Hz', '910 Hz', '3.6 kHz', '14 kHz']) {
      expect(find.text(hz), findsOneWidget, reason: hz);
    }
    expect(find.text('0 dB'), findsWidgets); // eje + valores sin ganancia
    expect(find.text('+12'), findsOneWidget);
    expect(find.text('−12'), findsOneWidget);

    // Preajustes en fila deslizable dentro de la tarjeta.
    expect(find.text('PREAJUSTES'), findsOneWidget);
    expect(find.text('Plano'), findsOneWidget);
    expect(find.text('Más graves'), findsOneWidget);

    // Hasta el final. El arrastre va sobre la curva (y=120): el centro de la
    // lista cae sobre un fader y su GestureDetector se queda con el gesto,
    // con lo que la lista no llegaría a moverse.
    await tester.dragFrom(const Offset(400, 120), const Offset(0, -400));
    await tester.pump();
    expect(find.text('Refuerzo de graves'), findsOneWidget);
    expect(find.text('Sonido envolvente'), findsOneWidget);
    expect(find.text('Restablecer'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
