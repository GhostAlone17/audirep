import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audi_rep/features/settings/sleep_timer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SleepTimerState inicializa inactivo', () {
    final state = const SleepTimerState();
    expect(state.isActive, false);
    expect(state.mode, SleepTimerMode.none);
    expect(state.remaining, Duration.zero);
  });

  test('SleepTimerState copyWith funciona', () {
    final state = const SleepTimerState();
    final modified = state.copyWith(
      mode: SleepTimerMode.minutes30,
      remaining: const Duration(minutes: 30),
      isActive: true,
    );
    expect(modified.mode, SleepTimerMode.minutes30);
    expect(modified.remaining.inMinutes, 30);
    expect(modified.isActive, true);
  });

  test('El temporizador usa los minutos exactos elegidos', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(sleepTimerProvider.notifier);

    for (final minutes in [5, 10, 20, 90]) {
      notifier.startMinutes(minutes);
      expect(
        container.read(sleepTimerProvider).remaining,
        Duration(minutes: minutes),
      );
    }
    notifier.stop();
  });
}
