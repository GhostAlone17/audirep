import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/widgets/choice_button.dart';
import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const List<String> _labels = ['60 Hz', '230 Hz', '910 Hz', '3.6 kHz', '14 kHz'];

/// Color del trazo de los faders (fijo, igual que en el boceto).
const Color _trackColor = Color(0xFF2B3A5C);

/// Ecualizador "Estudio": una tarjeta con curva + faders legibles + preajustes
/// en fila, y otra con graves y envolvente.
class EqualizerScreen extends ConsumerWidget {
  const EqualizerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(equalizerProvider);
    final notifier = ref.read(equalizerProvider.notifier);
    final enabled = state.isEnabled;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ecualizador'),
        actions: [
          Semantics(
            label: 'Activar ecualizador',
            child: Switch(value: enabled, onChanged: notifier.setEnabled),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // ── Tarjeta grande: curva + faders + preajustes ──
            _Card(
              child: Column(
                children: [
                  // Curva con rejilla y puntos por banda.
                  SizedBox(
                    height: 110,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CurvePainter(
                              gains: List.of(state.gains),
                              color: enabled
                                  ? AppTheme.accent
                                  : Colors.grey,
                            ),
                          ),
                        ),
                        const Positioned(
                          left: 4,
                          top: 6,
                          child: _AxisLabel('+12'),
                        ),
                        const Positioned(
                          left: 4,
                          top: 47,
                          child: _AxisLabel('0 dB'),
                        ),
                        const Positioned(
                          left: 4,
                          top: 88,
                          child: _AxisLabel('−12'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 14),

                  // Faders verticales: valor encima, Hz debajo.
                  Row(
                    children: [
                      for (var i = 0; i < eqFrequencies.length; i++)
                        Expanded(
                          child: _Band(
                            label: _labels[i],
                            value: state.gains[i],
                            onChanged: enabled
                                ? (v) => notifier.setBandLevel(i, v)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 14),

                  Text(
                    'PREAJUSTES',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Fila deslizable con degradado de desvanecimiento.
                  SizedBox(
                    height: 44,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                for (final name in [
                                  ...eqPresets.keys,
                                  eqCustomPreset
                                ]) ...[
                                  ChoiceButton(
                                    label: name,
                                    // Sin palomita: el ancho no cambia al elegir.
                                    selected: state.presetName == name,
                                    onTap: enabled
                                        ? () => notifier.applyPreset(name)
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Container(
                              width: 46,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    Colors.transparent,
                                    AppTheme.cardDark,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Graves y envolvente ──
            _Card(
              child: Column(
                children: [
                  _Strength(
                    icon: Icons.speaker_rounded,
                    title: 'Refuerzo de graves',
                    value: state.bass,
                    onChanged: enabled ? notifier.setBass : null,
                  ),
                  const SizedBox(height: 14),
                  _Strength(
                    icon: Icons.surround_sound_rounded,
                    title: 'Sonido envolvente',
                    value: state.surround,
                    onChanged: enabled ? notifier.setSurround : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Algunos teléfonos no tienen todos los efectos; el envolvente '
              'suele notarse solo con audífonos.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),

            // ── Restablecer: compacto, a la derecha ──
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: notifier.reset,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Restablecer'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    side: BorderSide(color: AppTheme.cardDarkHover),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

/// Etiqueta de eje de la curva (+12, 0 dB, −12), con halo del color de la
/// tarjeta para que se lea sobre la línea.
class _AxisLabel extends StatelessWidget {
  final String text;
  const _AxisLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppTheme.textSecondary.withValues(alpha: 0.65),
        fontSize: 10,
        shadows: [
          Shadow(color: AppTheme.cardDark, blurRadius: 4),
          Shadow(color: AppTheme.cardDark, blurRadius: 4),
        ],
      ),
    );
  }
}

/// Deslizador vertical de una banda: valor dB encima (resaltado si no es
/// cero), fader propio con marca de 0 dB y Hz debajo.
class _Band extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double>? onChanged;

  const _Band({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final db = value.round();
    final hot = db != 0;
    final small = TextStyle(color: AppTheme.textSecondary, fontSize: 12);

    return Column(
      children: [
        Text(
          '${db > 0 ? '+' : ''}$db dB',
          maxLines: 1,
          style: TextStyle(
            color: hot ? AppTheme.primaryLight : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: hot ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: SizedBox(
            width: 44,
            height: 170,
            child: _VerticalFader(
              value: value,
              semanticLabel: '$label, ${value.round()} decibelios',
              onChanged: onChanged,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, maxLines: 1, style: small),
      ],
    );
  }
}

/// Fader vertical con trazo fino, marca de 0 dB y thumb con halo. El arrastre
/// vertical recorre el rango completo en pasos de 1 dB.
class _VerticalFader extends StatelessWidget {
  final double value;
  final String semanticLabel;
  final ValueChanged<double>? onChanged;

  const _VerticalFader({
    required this.value,
    required this.semanticLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;

    return Semantics(
      slider: true,
      value: '${value.round()} dB',
      label: semanticLabel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (details) {
              final change = onChanged;
              if (change == null) return;
              // dy = 0 arriba → +12 dB; dy = alto abajo → −12 dB.
              final t =
                  1 - details.localPosition.dy / constraints.maxHeight;
              final db = (t * 2 * eqMaxDb - eqMaxDb)
                  .roundToDouble()
                  .clamp(-eqMaxDb.toDouble(), eqMaxDb.toDouble());
              if (db != value) change(db);
            },
            child: CustomPaint(
              painter: _FaderPainter(value: value, enabled: enabled),
              child: const SizedBox.expand(),
            ),
          );
        },
      ),
    );
  }
}

/// Pinta el fader: trazo base, trazo activo desde el fondo, marca de 0 dB y
/// thumb con halo.
class _FaderPainter extends CustomPainter {
  final double value;
  final bool enabled;

  _FaderPainter({required this.value, required this.enabled});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    double y(double db) =>
        size.height - (db + eqMaxDb) / (2 * eqMaxDb) * size.height;

    // Trazo base.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 2, 0, 4, size.height),
        const Radius.circular(2),
      ),
      Paint()..color = _trackColor,
    );

    // Trazo activo: desde el fondo hasta el thumb (como en el boceto).
    final thumbY = y(value);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 2, thumbY, 4, size.height - thumbY),
        const Radius.circular(2),
      ),
      Paint()
        ..color = enabled
            ? AppTheme.primary
            : Colors.white.withValues(alpha: 0.2),
    );

    // Marca de 0 dB (20 × 2, blanca al 30 %).
    final zeroY = y(0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 10, zeroY - 1, 20, 2),
        const Radius.circular(1),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );

    // Halo + thumb (18 px).
    canvas.drawCircle(
      Offset(cx, thumbY),
      14,
      Paint()..color = AppTheme.primary.withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      Offset(cx, thumbY),
      9,
      Paint()
        ..color = enabled
            ? AppTheme.primary
            : Colors.white.withValues(alpha: 0.3),
    );
  }

  @override
  bool shouldRepaint(_FaderPainter old) =>
      old.value != value || old.enabled != enabled;
}

class _Strength extends StatelessWidget {
  final IconData icon;
  final String title;
  final int value;
  final ValueChanged<int>? onChanged;

  const _Strength({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    final percent = (value / 10).round();
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: AppTheme.accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(color: AppTheme.textPrimary),
              ),
            ),
            Text(
              '$percent%',
              style: TextStyle(
                color: percent != 0
                    ? AppTheme.primary
                    : AppTheme.textSecondary,
                fontWeight: percent != 0 ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
        Slider(
          value: value.toDouble(),
          max: 1000,
          activeColor: AppTheme.accent,
          onChanged: change == null ? null : (v) => change(v.round()),
        ),
      ],
    );
  }
}

/// Dibuja la forma de la ecualización: rejilla (+12/0/−12, la central
/// punteada), relleno degradado bajo la curva y un punto por banda.
class _CurvePainter extends CustomPainter {
  final List<double> gains;
  final Color color;

  _CurvePainter({required this.gains, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    const edge = 14.0;

    // Líneas guía: +12 y −12 tenues, 0 dB punteada.
    final guide = Paint()..color = Colors.white.withValues(alpha: 0.07);
    canvas.drawLine(const Offset(0, edge), Offset(size.width, edge), guide);
    canvas.drawLine(
      Offset(0, size.height - edge),
      Offset(size.width, size.height - edge),
      guide,
    );
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, middle), Offset(x + 5, middle), dash);
    }

    // Puntos de cada banda y trazo de la curva.
    final step = size.width / gains.length;
    final points = [
      for (var i = 0; i < gains.length; i++)
        Offset(
          step * (i + 0.5),
          middle - gains[i] / eqMaxDb * (middle - edge),
        ),
    ];
    final path = Path()
      ..moveTo(0, points.first.dy)
      ..lineTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final x = (a.dx + b.dx) / 2;
      path.cubicTo(x, a.dy, x, b.dy, b.dx, b.dy);
    }
    path.lineTo(size.width, points.last.dy);

    // Relleno con degradado hacia abajo.
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.35),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Punto por banda (borde del color de la tarjeta).
    final dot = Paint()..color = color;
    final ring = Paint()
      ..color = AppTheme.cardDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final p in points) {
      canvas.drawCircle(p, 4.5, dot);
      canvas.drawCircle(p, 4.5, ring);
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.color != color || !_same(old.gains, gains);

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
