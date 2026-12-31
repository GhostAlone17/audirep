import 'dart:async';
import 'dart:math' as math;

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/startup/startup_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Capa de arranque sobre la app: se quita sola al terminar o, si algo se
/// traba, pasado un tiempo límite (la Biblioteca ya tiene "Reintentar").
class StartupOverlay extends ConsumerStatefulWidget {
  const StartupOverlay({super.key});

  @override
  ConsumerState<StartupOverlay> createState() => _StartupOverlayState();
}

class _StartupOverlayState extends ConsumerState<StartupOverlay> {
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    _restartTimeout(ref.read(startupPhaseProvider));
  }

  /// Cada paso tiene su propio margen. Sin pantalla no corre el reloj, y con
  /// el diálogo de permiso se le da tiempo al usuario para contestar.
  void _restartTimeout(StartupPhase phase) {
    _timeout?.cancel();
    final limit = switch (phase) {
      StartupPhase.loading || StartupPhase.restoring =>
        const Duration(seconds: 8),
      StartupPhase.askingPermission => const Duration(seconds: 60),
      StartupPhase.waitingForActivity || StartupPhase.done => null,
    };
    if (limit == null) return;
    _timeout = Timer(limit, () {
      ref.read(startupPhaseProvider.notifier).state = StartupPhase.done;
    });
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(startupPhaseProvider, (_, next) => _restartTimeout(next));
    final phase = ref.watch(startupPhaseProvider);
    if (phase == StartupPhase.done) return const SizedBox.shrink();
    return SplashView(
      message: phase == StartupPhase.restoring
          ? 'Restaurando tu última canción…'
          : 'Cargando tu biblioteca…',
    );
  }
}

/// Barras de ecualizador, nombre y estado, con los colores del tema elegido.
class SplashView extends StatefulWidget {
  const SplashView({super.key, required this.message});

  final String message;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  static const List<double> _heights = [40, 72, 112, 88, 128, 64, 96, 48];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con "quitar animaciones" en el sistema, las barras quedan quietas.
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Alto relativo de una barra (0.45 a 1), desfasado según su posición.
  double _scale(int i) {
    final angle = 2 * math.pi * (_controller.value - i * 0.11);
    return 0.725 + 0.275 * math.cos(angle);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.bgDark,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 140,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < _heights.length; i++)
                      Container(
                        width: 12,
                        height: _heights[i] * _scale(i),
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'AudiRep',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w400,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
