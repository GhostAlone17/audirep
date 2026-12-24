import 'package:audi_rep/features/player/play_counter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const total = Duration(seconds: 10);
  late PlayCounter counter;
  setUp(() => counter = PlayCounter());

  int play(int from, int to, {String id = 'a'}) {
    var count = 0;
    for (var s = from; s <= to; s++) {
      if (counter.update(
        songId: id,
        position: Duration(seconds: s),
        duration: total,
        playing: true,
      )) {
        count++;
      }
    }
    return count;
  }

  test('cuenta una vez al escuchar la mitad', () {
    expect(play(0, 4), 0);
    expect(play(5, 10), 1);
  });

  test('adelantar la barra no cuenta', () {
    expect(play(0, 1), 0);
    expect(play(8, 10), 0);
  });

  test('repetir la canción vuelve a contar', () {
    expect(play(0, 10), 1);
    expect(play(0, 10), 1);
  });
}
