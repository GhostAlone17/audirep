import 'package:flutter/material.dart';

/// Lista con barra de desplazamiento que se puede arrastrar para ir rápido
/// arriba o abajo.
class FastScrollbar extends StatefulWidget {
  /// Construye la lista; debe usar el [ScrollController] recibido.
  final Widget Function(ScrollController controller) builder;

  const FastScrollbar({super.key, required this.builder});

  @override
  State<FastScrollbar> createState() => _FastScrollbarState();
}

class _FastScrollbarState extends State<FastScrollbar> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawScrollbar(
      controller: _controller,
      interactive: true,
      thickness: 7,
      radius: const Radius.circular(4),
      minThumbLength: 56,
      thumbColor:
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
      child: widget.builder(_controller),
    );
  }
}
