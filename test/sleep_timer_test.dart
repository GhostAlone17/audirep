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
}
