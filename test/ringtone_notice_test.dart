import 'package:audi_rep/core/files/ringtone_notice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RingtoneNotice? notice(RingtoneStage s) => ringtoneNotice(
        s,
        songTitle: 'Mi canción',
        start: 42,
        length: 25,
      );

  test('el reloj da minutos y segundos con dos cifras', () {
    expect(clock(0), '0:00');
    expect(clock(42), '0:42');
    expect(clock(65), '1:05');
    expect(clock(600), '10:00');
  });

  test('el tramo se escribe de inicio a fin', () {
    expect(rangeLabel(42, 25), '0:42 – 1:07');
    expect(rangeLabel(0, 25), '0:00 – 0:25');
  });

  test('el formulario no tiene aviso', () {
    expect(notice(RingtoneStage.form), isNull);
  });

  test('guardando: dice el tramo y no hay botones', () {
    final n = notice(RingtoneStage.saving)!;
    expect(n.tone, NoticeTone.working);
    expect(n.detail.contains('0:42 a 1:07'), isTrue);
    expect(n.primaryLabel, isNull);
    expect(n.secondaryLabel, isNull);
  });

  test('listo: confirma canción, tramo y duración, y deja terminar', () {
    final n = notice(RingtoneStage.done)!;
    expect(n.tone, NoticeTone.success);
    expect(n.detail.contains('Mi canción'), isTrue);
    expect(n.detail.contains('0:42 a 1:07'), isTrue);
    expect(n.detail.contains('25 s'), isTrue);
    expect(n.caption, isNotNull);
    expect(n.primaryLabel, 'Terminar');
    expect(n.secondaryLabel, 'Cambiar tramo');
  });

  test('permisos y fallo: explican qué hacer y ofrecen salida', () {
    for (final stage in [
      RingtoneStage.permission,
      RingtoneStage.storage,
      RingtoneStage.failed,
    ]) {
      final n = notice(stage)!;
      expect(n.title.isNotEmpty, isTrue);
      expect(n.detail.isNotEmpty, isTrue);
      expect(n.primaryLabel, isNotNull);
      expect(n.secondaryLabel, isNotNull);
    }
    expect(notice(RingtoneStage.permission)!.tone, NoticeTone.attention);
    expect(notice(RingtoneStage.failed)!.tone, NoticeTone.problem);
    expect(notice(RingtoneStage.failed)!.detail.contains('sigue igual'), isTrue);
  });
}
