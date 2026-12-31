import 'package:audi_rep/app.dart';
import 'package:audi_rep/features/startup/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pinta la pantalla de carga mientras arrancan los servicios y después monta
/// la app debajo de ella.
///
/// El arranque lo lanza `main()`, no este widget: desde un widget de inicio no
/// hay pantalla y los servicios deben iniciar igual.
class StartupGate extends StatelessWidget {
  const StartupGate({super.key, required this.boot});

  final Future<ProviderContainer> boot;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: FutureBuilder<ProviderContainer>(
        future: boot,
        builder: (context, snapshot) {
          final container = snapshot.data;
          if (container == null) {
            return const SplashView(message: 'Cargando tu biblioteca…');
          }
          return UncontrolledProviderScope(
            container: container,
            child: const Stack(
              fit: StackFit.expand,
              children: [AudiRepApp(), StartupOverlay()],
            ),
          );
        },
      ),
    );
  }
}
