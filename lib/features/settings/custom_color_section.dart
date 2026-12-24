import 'dart:async';

import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/theme/color_math.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Color a tu gusto, debajo de los círculos de paletas.
///
/// Siempre hay una barra de tono: moverla cambia la app al instante, sin
/// elegir antes un color. "Más ajustes" despliega el cuadro de intensidad y
/// brillo, el código y "Restablecer".
class CustomColorSection extends ConsumerStatefulWidget {
  const CustomColorSection({super.key});

  @override
  ConsumerState<CustomColorSection> createState() => _CustomColorSectionState();
}

class _CustomColorSectionState extends ConsumerState<CustomColorSection> {
  /// Cada cuánto se repinta toda la app mientras se arrastra (los controles
  /// se mueven al instante; el tema, a este ritmo).
  static const Duration _throttle = Duration(milliseconds: 70);

  late final PaletteNotifier _notifier;
  late final AppPalette _before;
  final TextEditingController _hex = TextEditingController();
  final FocusNode _hexFocus = FocusNode();

  Hsv _hsv = const Hsv(22, 0.95, 0.91);
  String? _syncedId;
  bool _expanded = false;
  Timer? _timer;
  Hsv? _pending;

  @override
  void initState() {
    super.initState();
    _notifier = ref.read(paletteProvider.notifier);
    // Lo que había al abrir Ajustes: a esto vuelve "Restablecer".
    _before = ref.read(paletteProvider);
    _syncFrom(_before);
    // Si la paleta cambia por otro lado (un círculo, Restablecer), los
    // controles se ponen donde está su color.
    ref.listenManual(paletteProvider, (_, next) {
      if (next.id != _syncedId) setState(() => _syncFrom(next));
    });
  }

  void _syncFrom(AppPalette palette) {
    _syncedId = palette.id;
    _hsv = rgbToHsv(_primaryRgb(palette));
    _hex.text = formatHex(hsvToRgb(_hsv.h, _hsv.s, _hsv.v));
  }

  @override
  void dispose() {
    _timer?.cancel();
    final pending = _pending;
    if (pending != null) {
      // Algo sin soltar (se salió de la pantalla arrastrando): se guarda.
      final notifier = _notifier;
      scheduleMicrotask(() {
        notifier.select(
          AppPalette.custom(hsvToRgb(pending.h, pending.s, pending.v)),
        );
      });
    }
    _hex.dispose();
    _hexFocus.dispose();
    super.dispose();
  }

  int _primaryRgb(AppPalette p) =>
      p.isCustom ? p.customRgb : (p.primary.toARGB32() & 0xFFFFFF);

  /// Mueve los controles al momento y programa el cambio de tema.
  void _change(Hsv value) {
    setState(() => _hsv = value);
    _syncHexField();
    _pending = value;
    _timer ??= Timer(_throttle, () {
      _timer = null;
      final p = _pending;
      _pending = null;
      if (p != null && mounted) _applyPalette(p);
    });
  }

  void _applyPalette(Hsv value) {
    final palette = AppPalette.custom(hsvToRgb(value.h, value.s, value.v));
    _syncedId = palette.id;
    _notifier.select(palette, save: false);
  }

  /// Al soltar: aplica lo último y lo guarda.
  void _commit() {
    _timer?.cancel();
    _timer = null;
    final p = _pending;
    _pending = null;
    if (p != null) _applyPalette(p);
    _notifier.save();
  }

  void _syncHexField() {
    if (_hexFocus.hasFocus) return; // no pisar lo que se está escribiendo
    _hex.text = formatHex(hsvToRgb(_hsv.h, _hsv.s, _hsv.v));
  }

  void _onHexChanged(String text) {
    final rgb = parseHex(text);
    if (rgb == null) return;
    final hsv = rgbToHsv(rgb);
    setState(() => _hsv = hsv);
    _pending = hsv;
    _commit();
  }

  void _reset() => _notifier.select(_before);

  @override
  Widget build(BuildContext context) {
    ref.watch(paletteProvider); // repinta con los colores nuevos
    final accent = AppTheme.primaryLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Track(
          label: 'Tono',
          value: _hsv.h / 360,
          thumbColor: Color(0xFF000000 | hsvToRgb(_hsv.h, 1, 1)),
          onChanged: (v) => _change(_hsv.copyWith(h: v * 360)),
          onEnd: _commit,
          onStep: (dir) => _change(
            _hsv.copyWith(h: (_hsv.h + dir * 5) % 360),
          ),
          gradient: const LinearGradient(colors: [
            Color(0xFFFF0000),
            Color(0xFFFFFF00),
            Color(0xFF00FF00),
            Color(0xFF00FFFF),
            Color(0xFF0000FF),
            Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ]),
        ),
        const SizedBox(height: 4),
        Semantics(
          button: true,
          expanded: _expanded,
          label: _expanded ? 'Menos ajustes de color' : 'Más ajustes de color',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Text(
                    _expanded ? 'Menos ajustes' : 'Más ajustes',
                    style: TextStyle(
                      color: accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: accent,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 10),
          _SaturationValueBox(
            hue: _hsv.h,
            saturation: _hsv.s,
            value: _hsv.v,
            color: Color(0xFF000000 | hsvToRgb(_hsv.h, _hsv.s, _hsv.v)),
            onChanged: (s, v) => _change(_hsv.copyWith(s: s, v: v)),
            onEnd: _commit,
          ),
          const SizedBox(height: 12),
          const _Preview(),
          const SizedBox(height: 12),
          // Sin `stretch`: Ajustes es una lista con altura libre y estirar la
          // fila le exigía altura infinita (bloque negro interminable).
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _hex,
                  focusNode: _hexFocus,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  maxLength: 7,
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Código',
                    counterText: '',
                    filled: true,
                    fillColor: AppTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: _onHexChanged,
                  onSubmitted: (_) {
                    _hexFocus.unfocus();
                    _syncHexField();
                  },
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent),
                  minimumSize: const Size(0, 56),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Restablecer',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Vista previa de cómo se ve el tema (mini reproductor).
class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppTheme.bgDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.music_note_rounded, color: AppTheme.primaryLight),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Así se ve en la app',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Artista',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Barra con degradado y un círculo que se arrastra (tono).
class _Track extends StatelessWidget {
  const _Track({
    required this.label,
    required this.value,
    required this.gradient,
    required this.thumbColor,
    required this.onChanged,
    required this.onEnd,
    required this.onStep,
  });

  final String label;
  final double value; // 0–1
  final Gradient gradient;
  final Color thumbColor;
  final ValueChanged<double> onChanged;
  final VoidCallback onEnd;

  /// Para accesibilidad: +1 / -1.
  final ValueChanged<int> onStep;

  static const double _thumb = 28;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      label: label,
      value: '${(value * 360).round()} grados',
      // Con onIncrease/onDecrease, Flutter exige value + increasedValue
      // (y decreasedValue) juntos, o ninguno: sin esto revienta en runtime.
      increasedValue: '${((value * 360 + 5) % 360).round()} grados',
      decreasedValue: '${((value * 360 + 355) % 360).round()} grados',
      onIncrease: () => onStep(1),
      onDecrease: () => onStep(-1),
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          double fraction(Offset p) => (p.dx / width).clamp(0.0, 1.0);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => onChanged(fraction(d.localPosition)),
            onPanUpdate: (d) => onChanged(fraction(d.localPosition)),
            onPanEnd: (_) => onEnd(),
            onTapDown: (d) => onChanged(fraction(d.localPosition)),
            onTapUp: (_) => onEnd(),
            child: SizedBox(
              height: 40,
              child: Stack(
                alignment: Alignment.centerLeft,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 14,
                    decoration: BoxDecoration(
                      gradient: gradient,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  Positioned(
                    left: value * width - _thumb / 2,
                    child: Container(
                      width: _thumb,
                      height: _thumb,
                      decoration: BoxDecoration(
                        color: thumbColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Color(0x80000000), blurRadius: 3),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Cuadro de intensidad (horizontal) y brillo (vertical) para un tono.
class _SaturationValueBox extends StatelessWidget {
  const _SaturationValueBox({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.color,
    required this.onChanged,
    required this.onEnd,
  });

  final double hue;
  final double saturation;
  final double value;
  final Color color;
  final void Function(double saturation, double value) onChanged;
  final VoidCallback onEnd;

  static const double _height = 150;
  static const double _thumb = 26;

  @override
  Widget build(BuildContext context) {
    final pureHue = Color(0xFF000000 | hsvToRgb(hue, 1, 1));

    return Semantics(
      label: 'Intensidad y brillo',
      value: 'Intensidad ${(saturation * 100).round()} por ciento, '
          'brillo ${(value * 100).round()} por ciento',
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          void update(Offset p) => onChanged(
                (p.dx / width).clamp(0.0, 1.0),
                1 - (p.dy / _height).clamp(0.0, 1.0),
              );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => update(d.localPosition),
            onPanUpdate: (d) => update(d.localPosition),
            onPanEnd: (_) => onEnd(),
            onTapDown: (d) => update(d.localPosition),
            onTapUp: (_) => onEnd(),
            child: SizedBox(
              height: _height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.white, pureHue],
                          ),
                        ),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [Colors.black, Color(0x00000000)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: saturation * width - _thumb / 2,
                    top: (1 - value) * _height - _thumb / 2,
                    child: Container(
                      width: _thumb,
                      height: _thumb,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Color(0x80000000), blurRadius: 3),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
