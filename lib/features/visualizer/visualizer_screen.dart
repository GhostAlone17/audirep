import 'dart:async';
import 'dart:math' as math;

import 'package:audi_rep/core/permissions/permissions_service.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/play_queue.dart';
import 'package:audi_rep/features/playlists/playlist_picker_sheet.dart';
import 'package:audi_rep/features/visualizer/live_visualizer.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Pantalla del visualizador de audio con controles modernos.
class VisualizerScreen extends ConsumerStatefulWidget {
  final Song song;

  const VisualizerScreen({super.key, required this.song});

  @override
  ConsumerState<VisualizerScreen> createState() => _VisualizerScreenState();
}

/// Orientación de la pantalla de ondas.
enum OrientationLock {
  auto('Giro automático', Icons.screen_rotation_rounded, []),
  portrait('Fija en vertical', Icons.stay_current_portrait_rounded, [
    DeviceOrientation.portraitUp,
  ]),
  landscape('Fija en horizontal', Icons.stay_current_landscape_rounded, [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  const OrientationLock(this.label, this.icon, this.orientations);

  final String label;
  final IconData icon;

  /// Lista vacía = lo que diga el sistema.
  final List<DeviceOrientation> orientations;
}

class _VisualizerScreenState extends ConsumerState<VisualizerScreen> {
  static const String _styleKey = 'visualizer.style';
  static const String _orientationKey = 'visualizer.orientation';
  static const Duration _controlsTimeout = Duration(seconds: 4);

  int _styleIndex = 0;
  OrientationLock _lock = OrientationLock.auto;
  bool _fullscreen = false;
  bool _showControls = true;
  Timer? _hideTimer;

  // Cache styles so they persist across rebuilds (el líquido conserva su movimiento).
  late final List<VisualizerStyle> _styles = [
    BarsStyle(),
    RadialStyle(),
    LiquidStyle(),
    OscilloscopeStyle(),
  ];

  late final AudioPlayerService _player;

  @override
  void initState() {
    super.initState();
    _player = ref.read(audioPlayerServiceProvider.notifier);
    unawaited(_keepScreenOn(true));
    unawaited(_restorePreferences());
    // El Visualizer de Android requiere RECORD_AUDIO. Sin permiso la pantalla
    // sigue funcionando (barras en reposo), solo que sin datos de audio.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final granted = await ref
          .read(permissionsServiceProvider)
          .requestMicrophonePermission(context);
      if (granted && mounted) await _player.startVisualizer();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    unawaited(_keepScreenOn(false));
    unawaited(_player.stopVisualizer());
    // El resto de la app vuelve a su comportamiento normal.
    SystemChrome.setPreferredOrientations(const []);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {} // plugin no disponible (pruebas)
  }

  Future<void> _restorePreferences() async {
    final prefs = ref.read(appPreferencesProvider);
    final style = await prefs.getString(_styleKey);
    final lock = await prefs.getString(_orientationKey);
    if (!mounted) return;
    setState(() {
      // "Partículas" se sustituyó por "Líquido".
      final wanted = style == 'Partículas' ? 'Líquido' : style;
      final index = _styles.indexWhere((s) => s.name == wanted);
      if (index >= 0) _styleIndex = index;
      _lock = OrientationLock.values.asNameMap()[lock] ?? OrientationLock.auto;
    });
    if (_fullscreen) SystemChrome.setPreferredOrientations(_lock.orientations);
  }

  void _selectStyle(int index) {
    setState(() => _styleIndex = index);
    ref.read(appPreferencesProvider).setString(_styleKey, _styles[index].name);
    _restartHideTimer();
  }

  void _cycleOrientation() {
    final next = OrientationLock
        .values[(_lock.index + 1) % OrientationLock.values.length];
    setState(() => _lock = next);
    SystemChrome.setPreferredOrientations(next.orientations);
    ref.read(appPreferencesProvider).setString(_orientationKey, next.name);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(next.label),
        duration: const Duration(seconds: 1),
      ));
    _restartHideTimer();
  }

  void _setFullscreen(bool value) {
    setState(() {
      _fullscreen = value;
      _showControls = true;
    });
    SystemChrome.setEnabledSystemUIMode(
      value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    SystemChrome.setPreferredOrientations(
      value ? _lock.orientations : const [],
    );
    _restartHideTimer();
  }

  void _restartHideTimer() {
    _hideTimer?.cancel();
    if (!_fullscreen) return;
    _hideTimer = Timer(_controlsTimeout, () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _restartHideTimer();
  }

  @override
  Widget build(BuildContext context) {
    // Avisa si la canción no se pudo reproducir (archivo borrado, etc.).
    ref.listen<String?>(
      audioPlayerServiceProvider.select((s) => s.errorMessage),
      (prev, next) {
        if (next != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(next)));
        }
      },
    );

    // Use select to only rebuild when isPlaying changes (not on every position tick).
    final isPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.isPlaying),
    );
    final currentSong = ref.watch(
      audioPlayerServiceProvider.select((s) => s.currentSong),
    );
    final song = currentSong ?? widget.song;
    final hasNext = ref.watch(
      audioPlayerServiceProvider.select((s) => s.hasNext),
    );

    return PopScope(
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setFullscreen(false);
      },
      child: Scaffold(
        backgroundColor: AppTheme.bgDark,
        body: _fullscreen
            ? _buildFullscreen(song, isPlaying, hasNext)
            : _buildNormal(song, isPlaying, hasNext),
      ),
    );
  }

  Widget _buildNormal(Song song, bool isPlaying, bool hasNext) {
    return SafeArea(
      child: OrientationBuilder(
        builder: (context, orientation) {
          final controls = _buildBottomControls(
            isPlaying: isPlaying,
            hasNext: hasNext,
            song: song,
          );
          if (orientation == Orientation.landscape) {
            return Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _buildStage(song, isPlaying)),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(child: controls),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              _buildHeader(),
              _buildStyleSelector(),
              Expanded(child: _buildStage(song, isPlaying)),
              controls,
            ],
          );
        },
      ),
    );
  }

  /// Carátula y ondas. En estilo radial las ondas rodean la carátula; en los
  /// demás la carátula va arriba y las ondas debajo.
  Widget _buildStage(Song song, bool isPlaying) {
    final audioId = int.tryParse(song.id) ?? 0;
    final visualizer = LiveVisualizer(
      stream: _player.visualizerStream,
      style: _styles[_styleIndex],
      isPlaying: isPlaying,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (_styles[_styleIndex] is RadialStyle) {
            final side = constraints.biggest.shortestSide;
            final art = side * RadialStyle.innerFactor * 2 - 16;
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(child: visualizer),
                if (art > 0)
                  ClipOval(
                    child: AlbumArtWidget(
                      key: ValueKey(audioId),
                      audioId: audioId,
                      size: art,
                    ),
                  ),
              ],
            );
          }
          final waveHeight = (constraints.maxHeight * 0.3).clamp(40.0, 160.0);
          return Column(
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: AlbumArtWidget(
                      key: ValueKey(audioId),
                      audioId: audioId,
                      size: double.infinity,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: waveHeight,
                width: double.infinity,
                child: visualizer,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFullscreen(Song song, bool isPlaying, bool hasNext) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleControls,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: LiveVisualizer(
              stream: _player.visualizerStream,
              style: _styles[_styleIndex],
              isPlaying: isPlaying,
            ),
          ),
          AnimatedOpacity(
            opacity: _showControls ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: IgnorePointer(
              ignoring: !_showControls,
              child: SafeArea(
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildStyleSelector(),
                    const Spacer(),
                    Text(
                      '${song.title} · ${song.artist}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    const _MainControls(),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          _ControlButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Volver',
            onTap: () => Navigator.of(context).maybePop(),
            size: 20,
          ),
          const Spacer(),
          if (_fullscreen) ...[
            _ControlButton(
              icon: _lock.icon,
              tooltip: _lock.label,
              onTap: _cycleOrientation,
              size: 20,
            ),
            const SizedBox(width: 8),
          ],
          _ControlButton(
            icon: _fullscreen
                ? Icons.fullscreen_exit_rounded
                : Icons.fullscreen_rounded,
            tooltip: _fullscreen
                ? 'Salir de pantalla completa'
                : 'Pantalla completa',
            onTap: () => _setFullscreen(!_fullscreen),
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildStyleSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: List.generate(_styles.length, (i) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(_styles[i].name),
              selected: i == _styleIndex,
              showCheckmark: false,
              selectedColor: AppTheme.primary,
              onSelected: (_) => _selectStyle(i),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBottomControls({
    required bool isPlaying,
    required bool hasNext,
    required Song song,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Título, artista y acciones de la canción (favorito / playlist).
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                  ],
                ),
              ),
              _SongActions(song: song),
            ],
          ),
          const SizedBox(height: 12),

          // Isolated progress bar (only this rebuilds on position ticks)
          const _ProgressBar(),
          const SizedBox(height: 12),

          const _MainControls(),
        ],
      ),
    );
  }

}

/// Mensaje corto al cambiar de modo (aleatorio / repetir).
void _hint(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Favorito y "agregar a playlist" de la canción actual.
class _SongActions extends ConsumerWidget {
  final Song song;
  const _SongActions({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(song.id)),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
          iconSize: 26,
          color: isFavorite ? Colors.redAccent : Colors.white,
          icon: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            ref.read(libraryProvider.notifier).toggleFavorite(song.id);
          },
        ),
        IconButton(
          tooltip: 'Agregar a playlist',
          iconSize: 26,
          color: Colors.white,
          icon: const Icon(Icons.playlist_add_rounded),
          onPressed: () => showPlaylistPicker(context, song),
        ),
      ],
    );
  }
}

/// Aleatorio · anterior · play/pausa · siguiente · repetir.
class _MainControls extends ConsumerWidget {
  const _MainControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(audioPlayerServiceProvider.notifier);
    final isPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.isPlaying),
    );
    final hasNext = ref.watch(
      audioPlayerServiceProvider.select((s) => s.hasNext),
    );
    final shuffle = ref.watch(
      audioPlayerServiceProvider.select((s) => s.shuffle),
    );
    final repeat = ref.watch(
      audioPlayerServiceProvider.select((s) => s.repeat),
    );

    final repeatTooltip = switch (repeat) {
      RepeatSetting.off => 'Repetir: desactivado',
      RepeatSetting.all => 'Repetir: toda la lista',
      RepeatSetting.one => 'Repetir: una canción',
    };

    // FittedBox: en pantallas muy estrechas la fila se encoge en vez de
    // desbordarse.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ControlButton(
            icon: Icons.shuffle_rounded,
            tooltip: shuffle ? 'Aleatorio: activado' : 'Aleatorio: desactivado',
            active: shuffle,
            onTap: () {
              player.toggleShuffle();
              _hint(context, shuffle ? 'Orden normal' : 'Aleatorio activado');
            },
            size: 24,
          ),
          const SizedBox(width: 12),
          _ControlButton(
            icon: Icons.skip_previous_rounded,
            tooltip: 'Anterior',
            onTap: player.previous,
            size: 36,
          ),
          const SizedBox(width: 12),
          Tooltip(
            message: isPlaying ? 'Pausar' : 'Reproducir',
            child: GestureDetector(
              onTap: player.toggle,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _ControlButton(
            icon: Icons.skip_next_rounded,
            tooltip: 'Siguiente',
            // Deshabilitado en la última canción de la cola.
            onTap: hasNext ? player.next : null,
            size: 36,
          ),
          const SizedBox(width: 12),
          _ControlButton(
            icon: repeat == RepeatSetting.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            tooltip: repeatTooltip,
            active: repeat != RepeatSetting.off,
            onTap: () {
              player.cycleRepeat();
              _hint(
                context,
                switch (repeat) {
                  RepeatSetting.off => 'Repetir toda la lista',
                  RepeatSetting.all => 'Repetir una canción',
                  RepeatSetting.one => 'Repetición desactivada',
                },
              );
            },
            size: 24,
          ),
        ],
      ),
    );
  }
}

/// Barra de progreso aislada: solo ella se reconstruye con la posición.
///
/// Mientras el usuario arrastra, muestra el valor del arrastre y hace UN solo
/// `seek` al soltar (antes hacía un seek por cada movimiento del dedo).
class _ProgressBar extends ConsumerStatefulWidget {
  const _ProgressBar();

  @override
  ConsumerState<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends ConsumerState<_ProgressBar> {
  double? _dragValue; // 0..1 mientras se arrastra

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final position = ref.watch(
      audioPlayerServiceProvider.select((s) => s.position),
    );
    final duration = ref.watch(
      audioPlayerServiceProvider.select((s) => s.duration),
    );

    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;
    final value = (_dragValue ?? progress).clamp(0.0, 1.0);
    final shownPosition = _dragValue != null
        ? Duration(milliseconds: (value * duration.inMilliseconds).round())
        : position;

    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: AppTheme.primary,
            inactiveTrackColor: Colors.white24,
            thumbColor: AppTheme.primary,
            overlayColor: AppTheme.primary.withValues(alpha: 0.2),
          ),
          child: Slider(
            value: value,
            semanticFormatterCallback: (v) => _formatDuration(
              Duration(milliseconds: (v * duration.inMilliseconds).round()),
            ),
            onChanged: duration == Duration.zero
                ? null
                : (v) => setState(() => _dragValue = v),
            onChangeEnd: (v) async {
              await ref.read(audioPlayerServiceProvider.notifier).seek(
                    Duration(
                      milliseconds: (v * duration.inMilliseconds).round(),
                    ),
                  );
              if (mounted) setState(() => _dragValue = null);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(shownPosition),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                _formatDuration(duration),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Botón de control redondo (mínimo 48x48). Con [onTap] nulo se ve apagado
/// y no responde; con [active] se resalta (aleatorio / repetir activados).
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;
  final bool active;

  const _ControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 32,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final box = math.max(48.0, size + 16);
    final Color background = active
        ? AppTheme.primary.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: enabled ? 0.1 : 0.04);
    final Color foreground = active
        ? AppTheme.primaryLight
        : (enabled ? Colors.white : Colors.white30);
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: box / 2,
        child: Container(
          width: box,
          height: box,
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: Icon(icon, color: foreground, size: size),
        ),
      ),
    );
  }
}
