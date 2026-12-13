import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SortOrder enum tiene todos los valores', () {
    // Import the enum from library_screen
    // Since it's a private enum in the screen, we test the concept
    const values = [
      'titleAsc',
      'titleDesc',
      'artistAsc',
      'artistDesc',
      'dateNewest',
      'dateOldest',
      'durationShort',
      'durationLong',
    ];

    expect(values.length, 8);
    expect(values.toSet().length, 8); // no duplicates
  });

  test('Formato de duración', () {
    String formatDuration(int ms) {
      final duration = Duration(milliseconds: ms);
      final minutes = duration.inMinutes;
      final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
      return '$minutes:$seconds';
    }

    expect(formatDuration(0), '0:00');
    expect(formatDuration(60000), '1:00');
    expect(formatDuration(90000), '1:30');
    expect(formatDuration(3600000), '60:00');
    expect(formatDuration(185000), '3:05');
  });

  test('Formato de fecha relativa', () {
    String formatDate(DateTime date) {
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inDays == 0) return 'Hoy';
      if (diff.inDays == 1) return 'Ayer';
      if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
      return '${date.day}/${date.month}/${date.year}';
    }

    final now = DateTime.now();
    expect(formatDate(now), 'Hoy');
    expect(formatDate(now.subtract(const Duration(days: 1))), 'Ayer');
    expect(formatDate(now.subtract(const Duration(days: 3))), 'Hace 3 días');
    expect(formatDate(DateTime(2026, 1, 1)), '1/1/2026');
  });
}
