/// Etapas de la hoja del tono de llamada.
enum RingtoneStage {
  /// Eligiendo el tramo.
  form,

  /// Recortando y guardando.
  saving,

  /// Tono puesto.
  done,

  /// Falta "Modificar ajustes del sistema".
  permission,

  /// Falta el permiso de almacenamiento (Android 9 o anterior).
  storage,

  /// Algo falló; el tono anterior sigue igual.
  failed,
}

/// Cómo se ve el aviso: define el color y el icono.
enum NoticeTone { working, success, attention, problem }

/// Texto de la pantalla de aviso que sustituye al formulario.
class RingtoneNotice {
  const RingtoneNotice({
    required this.tone,
    required this.title,
    required this.detail,
    this.caption,
    this.primaryLabel,
    this.secondaryLabel,
  });

  final NoticeTone tone;
  final String title;
  final String detail;

  /// Nota pequeña al final (opcional).
  final String? caption;

  /// Botón principal; null mientras se guarda (no hay nada que tocar).
  final String? primaryLabel;
  final String? secondaryLabel;
}

/// "0:42" para 42 segundos; "1:05" para 65.
String clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// "0:42 – 1:07" para un tramo que empieza en 42 s y dura 25 s.
String rangeLabel(int start, int length) =>
    '${clock(start)} – ${clock(start + length)}';

/// Aviso de cada etapa; null en [RingtoneStage.form] (ahí se ve el
/// formulario).
RingtoneNotice? ringtoneNotice(
  RingtoneStage stage, {
  required String songTitle,
  required int start,
  required int length,
}) {
  final from = clock(start);
  final to = clock(start + length);
  return switch (stage) {
    RingtoneStage.form => null,
    RingtoneStage.saving => RingtoneNotice(
        tone: NoticeTone.working,
        title: 'Poniendo tu tono…',
        detail: 'Estamos recortando y guardando de $from a $to. '
            'Solo tarda un momento.',
      ),
    RingtoneStage.done => RingtoneNotice(
        tone: NoticeTone.success,
        title: '¡Listo! Ya es tu tono',
        detail: '«$songTitle» sonará de $from a $to ($length s) '
            'cuando te llamen.',
        caption: 'Tu canción original quedó intacta.',
        primaryLabel: 'Terminar',
        secondaryLabel: 'Cambiar tramo',
      ),
    RingtoneStage.permission => const RingtoneNotice(
        tone: NoticeTone.attention,
        title: 'Un último paso',
        detail: 'Android necesita tu permiso para cambiar el tono. Activa '
            '«Modificar ajustes del sistema» para AudiRep, regresa aquí y '
            'toca Continuar.',
        primaryLabel: 'Continuar',
        secondaryLabel: 'Ahora no',
      ),
    RingtoneStage.storage => const RingtoneNotice(
        tone: NoticeTone.attention,
        title: 'Necesitamos tu permiso',
        detail: 'Para guardar el tono, AudiRep necesita acceso al '
            'almacenamiento. Acéptalo y seguimos.',
        primaryLabel: 'Intentar de nuevo',
        secondaryLabel: 'Ahora no',
      ),
    RingtoneStage.failed => const RingtoneNotice(
        tone: NoticeTone.problem,
        title: 'No pudimos poner el tono',
        detail: 'No te preocupes: tu tono anterior sigue igual. Intenta de '
            'nuevo o elige otro tramo.',
        primaryLabel: 'Intentar de nuevo',
        secondaryLabel: 'Elegir otro tramo',
      ),
  };
}
