import 'dart:math' as math;

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/widgets/fast_scrollbar.dart';
import 'package:audi_rep/features/library/selection_state.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// ¿Es [songId] la canción cargada en el reproductor? Cada fila solo se
/// redibuja cuando su respuesta cambia.
final isNowPlayingProvider = Provider.family<bool, String>((ref, songId) {
  return ref.watch(
    audioPlayerServiceProvider.select((s) => s.currentSong?.id == songId),
  );
});

/// Fondo y texto de la fila que está sonando, según el tema elegido.
Color nowPlayingFill(Color base) =>
    Color.alphaBlend(AppTheme.primary.withValues(alpha: 0.22), base);

Color get nowPlayingText =>
    AppTheme.isLight ? AppTheme.primary : AppTheme.primaryLight;

/// Le dice a una fila si es la que está sonando.
class NowPlaying extends ConsumerWidget {
  const NowPlaying({super.key, required this.songId, required this.builder});

  final String songId;
  final Widget Function(BuildContext context, bool current) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      builder(context, ref.watch(isNowPlayingProvider(songId)));
}

/// Mini ecualizador encima de la carátula; quieto mientras está en pausa.
class NowPlayingArt extends ConsumerWidget {
  const NowPlayingArt({
    super.key,
    required this.current,
    required this.size,
    required this.child,
  });

  final bool current;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!current) return child;
    final playing = ref.watch(
      audioPlayerServiceProvider.select((s) => s.isPlaying),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(child: _Bars(playing: playing)),
          ),
        ],
      ),
    );
  }
}

class _Bars extends StatefulWidget {
  const _Bars({required this.playing});

  final bool playing;

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void _sync() {
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!widget.playing || still) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Bars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 4,
              height:
                  13 +
                  7 * math.sin(2 * math.pi * (_controller.value + i * 0.33)),
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

/// [FastScrollbar] para listas de canciones (filas del mismo alto): abre en la
/// canción actual, la sigue solo si ya se estaba viendo y ofrece un botón para
/// volver a ella.
class SongScrollbar extends StatelessWidget {
  const SongScrollbar({
    super.key,
    required this.songIds,
    required this.builder,
    this.top = 0,
    this.bottom = 0,
    this.openAtCurrent = true,
  });

  final List<String> songIds;
  final Widget Function(ScrollController controller) builder;

  /// Relleno vertical de la lista, para calcular dónde queda cada fila.
  final double top;
  final double bottom;

  /// En la búsqueda es false: los resultados se leen desde el principio.
  final bool openAtCurrent;

  @override
  Widget build(BuildContext context) {
    return FastScrollbar(
      builder: (controller) => _Follower(
        controller: controller,
        list: this,
        child: builder(controller),
      ),
    );
  }
}

class _Follower extends ConsumerStatefulWidget {
  const _Follower({
    required this.controller,
    required this.list,
    required this.child,
  });

  final ScrollController controller;
  final SongScrollbar list;
  final Widget child;

  @override
  ConsumerState<_Follower> createState() => _FollowerState();
}

class _FollowerState extends ConsumerState<_Follower> {
  bool _showButton = false;
  bool _positioned = false;
  int _touches = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _afterLayout();
  }

  @override
  void didUpdateWidget(_Follower oldWidget) {
    super.didUpdateWidget(oldWidget);
    _afterLayout();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  String? get _currentId =>
      ref.read(audioPlayerServiceProvider).currentSong?.id;

  /// Alto de una fila, deducido del tamaño total de la lista.
  double? _extent() {
    final count = widget.list.songIds.length;
    if (count == 0 || !widget.controller.hasClients) return null;
    final p = widget.controller.position;
    if (!p.hasContentDimensions || p.maxScrollExtent <= 0) return null;
    return (p.maxScrollExtent +
            p.viewportDimension -
            widget.list.top -
            widget.list.bottom) /
        count;
  }

  /// null si la canción no está en la lista o la lista cabe entera.
  bool? _isVisible(String? id) {
    final extent = _extent();
    final index = id == null ? -1 : widget.list.songIds.indexOf(id);
    if (extent == null || index < 0) return null;
    final p = widget.controller.position;
    final center = widget.list.top + (index + 0.5) * extent;
    return center > p.pixels && center < p.pixels + p.viewportDimension;
  }

  void _goToCurrent({required bool animate}) {
    final extent = _extent();
    final id = _currentId;
    final index = id == null ? -1 : widget.list.songIds.indexOf(id);
    if (extent == null || index < 0) return;
    final p = widget.controller.position;
    final target =
        (widget.list.top + index * extent - (p.viewportDimension - extent) / 2)
            .clamp(0.0, p.maxScrollExtent);
    if (animate) {
      widget.controller.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.controller.jumpTo(target);
    }
  }

  void _afterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = _currentId;
      if (!_positioned && id != null && widget.list.songIds.contains(id)) {
        _positioned = true;
        final untouched =
            widget.controller.hasClients &&
            widget.controller.position.pixels == 0;
        if (widget.list.openAtCurrent && untouched) {
          _goToCurrent(animate: false);
        }
      }
      _refresh();
    });
  }

  void _refresh() {
    if (!mounted) return;
    final show = _isVisible(_currentId) == false;
    if (show != _showButton) setState(() => _showButton = show);
  }

  void _onSongChanged(String? previous, String? next) {
    // Se mide antes de redibujar: ¿se estaba viendo la anterior?
    final following = _isVisible(previous) == true;
    final selecting = ref.read(selectionProvider).isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (following &&
          !selecting &&
          _touches == 0 &&
          _isVisible(next) == false) {
        _goToCurrent(animate: true);
      }
      _refresh();
    });
    if (previous == null) _afterLayout();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(
      audioPlayerServiceProvider.select((s) => s.currentSong?.id),
      _onSongChanged,
    );
    return Listener(
      onPointerDown: (_) => _touches++,
      onPointerUp: (_) => _touches = math.max(0, _touches - 1),
      onPointerCancel: (_) => _touches = math.max(0, _touches - 1),
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_showButton)
            Positioned(
              right: 16,
              bottom: 12,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: 'Ir a la canción actual',
                onPressed: () => _goToCurrent(animate: true),
                child: const Icon(Icons.my_location_rounded),
              ),
            ),
        ],
      ),
    );
  }
}
