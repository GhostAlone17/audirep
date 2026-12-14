import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const List<String> _labels = ['60', '230', '910', '3.6k', '14k'];

/// Ecualizador: curva, bandas, preajustes, graves y envolvente.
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Card(
              child: Column(
                children: [
                  SizedBox(
                    height: 90,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _CurvePainter(
                        gains: List.of(state.gains),
                        color: enabled ? AppTheme.accent : Colors.grey,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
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
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final name in [...eqPresets.keys, eqCustomPreset])
                  ChoiceChip(
                    label: Text(name),
                    // Sin palomita: el ancho no cambia al elegir.
                    showCheckmark: false,
                    selected: state.presetName == name,
                    selectedColor: AppTheme.primary,
                    backgroundColor: AppTheme.cardDark,
                    onSelected:
                        enabled ? (_) => notifier.applyPreset(name) : null,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _Card(
              child: Column(
                children: [
                  _Strength(
                    icon: Icons.speaker_rounded,
                    title: 'Refuerzo de graves',
                    value: state.bass,
                    onChanged: enabled ? notifier.setBass : null,
                  ),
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
            const Text(
              'Algunos teléfonos no tienen todos los efectos; el envolvente '
              'suele notarse solo con audífonos.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: notifier.reset,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Restablecer'),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

/// Deslizador vertical de una banda.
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
    const small = TextStyle(color: AppTheme.textSecondary, fontSize: 12);
    return Column(
      children: [
        Text('${db > 0 ? '+' : ''}$db dB', maxLines: 1, style: small),
        SizedBox(
          height: 170,
          child: RotatedBox(
            quarterTurns: -1,
            child: Slider(
              value: value,
              min: -eqMaxDb,
              max: eqMaxDb,
              divisions: (eqMaxDb * 2).round(),
              activeColor: AppTheme.primary,
              onChanged: onChanged,
              semanticFormatterCallback: (v) =>
                  '$label hercios, ${v.round()} decibelios',
            ),
          ),
        ),
        Text(label, style: small),
      ],
    );
  }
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
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: AppTheme.accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
            ),
            Text(
              '${(value / 10).round()}%',
              style: const TextStyle(color: AppTheme.textSecondary),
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

/// Dibuja la forma de la ecualización.
class _CurvePainter extends CustomPainter {
  final List<double> gains;
  final Color color;

  _CurvePainter({required this.gains, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    canvas.drawLine(
      Offset(0, middle),
      Offset(size.width, middle),
      Paint()..color = Colors.white24,
    );

    final step = size.width / gains.length;
    final points = [
      for (var i = 0; i < gains.length; i++)
        Offset(step * (i + 0.5), middle - gains[i] / eqMaxDb * (middle - 4)),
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

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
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
