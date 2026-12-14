import 'package:flutter/material.dart';

/// Texto de una línea que, si no cabe, se desliza de un lado a otro para
/// poder leerlo completo.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  const MarqueeText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
  });

  /// Posición del recorrido (0 = inicio, 1 = final) para el avance [t] del
  /// ciclo: pausa, ida, pausa y vuelta.
  static double progressAt(double t) {
    if (t < 0.15) return 0;
    if (t < 0.55) return (t - 0.15) / 0.4;
    if (t < 0.7) return 1;
    return 1 - (t - 0.7) / 0.3;
  }

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _overflow = 0;

  @override
  void initState() {
    super.initState();
    // Se crea en initState: si el texto nunca desborda, dispose() es la
    // primera vez que se toca el campo, y crear el ticker con el elemento
    // ya desactivado lanza "Looking up a deactivated widget's ancestor"
    // (rompe los tests; en release seria un fallo potencial al cerrar).
    _controller = AnimationController(vsync: this);
  }

  /// Ajusta la animación fuera del `build`.
  void _sync(double overflow) {
    if ((overflow - _overflow).abs() < 0.5) return;
    _overflow = overflow;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_overflow <= 0) {
        _controller.stop();
        return;
      }
      // Unos 40 px por segundo, más las pausas.
      _controller.duration =
          Duration(milliseconds: (_overflow / 40 * 2500).round() + 4000);
      _controller.repeat();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final width = painter.width.ceilToDouble();
        final height = painter.height.ceilToDouble();
        painter.dispose();

        final overflow = width - constraints.maxWidth;
        // Con las animaciones del sistema desactivadas se recorta con "…".
        final still = overflow <= 0 || MediaQuery.disableAnimationsOf(context);
        _sync(still ? 0 : overflow);

        if (still) {
          return Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: widget.textAlign,
            style: widget.style,
          );
        }
        return Semantics(
          label: widget.text,
          child: ExcludeSemantics(
            child: SizedBox(
              width: constraints.maxWidth,
              height: height,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  maxWidth: width,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        -overflow * MarqueeText.progressAt(_controller.value),
                        0,
                      ),
                      child: child,
                    ),
                    child: Text(
                      widget.text,
                      maxLines: 1,
                      softWrap: false,
                      style: widget.style,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
