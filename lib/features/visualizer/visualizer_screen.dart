import 'package:audi_rep/core/widgets/marquee_text.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:audi_rep/core/permissions/permissions_service.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/equalizer/equalizer_screen.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/library/widgets/album_art_widget.dart';
import 'package:audi_rep/features/library/widgets/song_detail_sheet.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/play_queue.dart';
import 'package:audi_rep/features/player/widgets/queue_sheet.dart';
import 'package:audi_rep/features/playlists/playlist_picker_sheet.dart';
import 'package:audi_rep/features/settings/settings_screen.dart';
import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:audi_rep/features/visualizer/live_visualizer.dart';
import 'package:audi_rep/features/visualizer/styles/aurora_style.dart';
import 'package:audi_rep/features/visualizer/styles/bars_style.dart';
import 'package:audi_rep/features/visualizer/styles/blocks_style.dart';
import 'package:audi_rep/features/visualizer/styles/fireflies_style.dart';
import 'package:audi_rep/features/visualizer/styles/highway_notes_styles.dart';
import 'package:audi_rep/features/visualizer/styles/liquid_style.dart';
import 'package:audi_rep/features/visualizer/styles/mirror_style.dart';
import 'package:audi_rep/features/visualizer/styles/mountain_style.dart';
import 'package:audi_rep/features/visualizer/styles/orb_style.dart';
import 'package:audi_rep/features/visualizer/styles/oscilloscope_style.dart';
import 'package:audi_rep/features/visualizer/styles/peak_style.dart';
import 'package:audi_rep/features/visualizer/styles/pulse_styles.dart';
import 'package:audi_rep/features/visualizer/styles/radial_style.dart';
import 'package:audi_rep/features/visualizer/styles/silk_style.dart';
import 'package:audi_rep/features/visualizer/styles/tide_style.dart';
import 'package:audi_rep/features/visualizer/styles/tunnel_style.dart';
import 'package:audi_rep/features/visualizer/styles/vu_cluster_style.dart';
import 'package:audi_rep/features/visualizer/styles/vu_style.dart';
import 'package:audi_rep/features/visualizer/styles/waveform_style.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:audi_rep/features/visualizer/visualizer_style.dart';
import 'package:audi_rep/features/visualizer/wave_style_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Reproductor: carátula con ondas, acciones de la canción, controles y una
/// barra de opciones (ondas, ecualizador, temporizador, cola, detalles).
class VisualizerScreen extends ConsumerStatefulWidget {
  final Song song;

  const VisualizerScreen({super.key, required this.song});

  @override
  ConsumerState<VisualizerScreen> createState() => _VisualizerScreenState();
}

class _VisualizerScreenState extends ConsumerState<VisualizerScreen> {
  static const Duration _controlsTimeout = Duration(seconds: 4);

  bool _fullscreen = false;
  bool _showControls = true;
  Timer? _hideTimer;

  // Se crean una vez para que conserven su estado entre reconstrucciones.
  late final Map<String, VisualizerStyle> _styles = {
    for (final s in <VisualizerStyle>[
      BarsStyle(),
      RadialStyle(),
      LiquidStyle(),
      OscilloscopeStyle(),
      MirrorStyle(),
      TunnelStyle(),
      BlocksStyle(),
      WaveformStyle(),
      HorizonStyle(),
      PeakStyle(),
      MountainStyle(),
      VuStyle(),
      VuClusterStyle(),
      HighwayStyle(),
      NeonFretStyle(),
      OrbitStyle(),
      StringsStyle(),
      GridStyle(),
      SpeakerStyle(),
      HelixStyle(),
      LightningStyle(),
      AuroraStyle(),
      TideStyle(),
      FirefliesStyle(),
      OrbStyle(),
      SilkStyle(),
    ])
      s.name: s,
  };

  late final AudioPlayerService _player;

  @override
  void initState() {
    super.initState();
    _player = ref.read(audioPlayerServiceProvider.notifier);
    unawaited(_keepScreenOn(true));
    BeatSync.position = () => _player.livePosition.inMilliseconds;
    // A partir de aquí el reproductor precalienta el análisis de ritmo de
    // cada canción, para que al abrirla ya esté sincronizada.
    unawaited(
        ref.read(appPreferencesProvider).setBool(BeatSync.usedPrefKey, true));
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
    BeatSync.clear();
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

  void _applyOrientation(OrientationLock lock) {
    ref.read(orientationLockProvider.notifier).select(lock);
    SystemChrome.setPreferredOrientations(lock.orientations);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(lock.label),
        duration: const Duration(seconds: 1),
      ));
    _restartHideTimer();
  }

  bool get _isPortrait =>
      MediaQuery.orientationOf(context) == Orientation.portrait;

  /// Cambia entre vertical y horizontal.
  void _rotate() => _applyOrientation(
      _isPortrait ? OrientationLock.landscape : OrientationLock.portrait);

  /// Fija la posición actual, o vuelve al giro automático.
  void _toggleLock() {
    final locked =
        ref.read(orientationLockProvider) != OrientationLock.auto;
    _applyOrientation(locked
        ? OrientationLock.auto
        : _isPortrait
            ? OrientationLock.portrait
            : OrientationLock.landscape);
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
      value ? ref.read(orientationLockProvider).orientations : const [],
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

  void _openPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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
    // Si cambia la orientación elegida en pantalla completa, se aplica ya.
    ref.listen<OrientationLock>(orientationLockProvider, (prev, next) {
      if (_fullscreen) SystemChrome.setPreferredOrientations(next.orientations);
    });

    final isPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.isPlaying),
    );
    final currentSong = ref.watch(
      audioPlayerServiceProvider.select((s) => s.currentSong),
    );
    final song = currentSong ?? widget.song;
    unawaited(BeatSync.follow(song.id, song.data));
    final style =
        _styles[ref.watch(visualizerStyleProvider)] ?? _styles.values.first;

    // El reproductor se pinta con el mismo modo que el resto de la app.
    return PopScope(
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setFullscreen(false);
      },
      child: Scaffold(
        backgroundColor: AppTheme.bgDark,
        body: _fullscreen
            ? _buildFullscreen(song, isPlaying, style)
            : _buildNormal(song, isPlaying, style),
      ),
    );
  }

  Widget _buildNormal(Song song, bool isPlaying, VisualizerStyle style) {
    return SafeArea(
      child: OrientationBuilder(
        builder: (context, orientation) {
          final controls = _buildBottomControls(song);
          if (orientation == Orientation.landscape) {
            return Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _buildStage(song, isPlaying, style)),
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
              Expanded(child: _buildStage(song, isPlaying, style)),
              controls,
            ],
          );
        },
      ),
    );
  }

  /// Carátula y ondas. En estilo radial las ondas rodean la carátula; en los
  /// demás la carátula va arriba y las ondas debajo (o al lado, si [wide]).
  Widget _buildStage(
    Song song,
    bool isPlaying,
    VisualizerStyle style, {
    EdgeInsets padding = const EdgeInsets.fromLTRB(20, 8, 20, 0),
    bool wide = false,
  }) {
    final audioId = int.tryParse(song.id) ?? 0;
    final visualizer = LiveVisualizer(
      stream: _player.visualizerStream,
      style: style,
      isPlaying: isPlaying,
    );

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (style is RadialStyle) {
            final side = constraints.biggest.shortestSide;
            final art = side * RadialStyle.innerFactor * 2 - 16;
            // La columna del reproductor entrega anchura suelta: sin un tamaño
            // explícito el Stack se encoge al de la carátula (su único hijo con
            // tamaño) y todo el círculo queda pintado DETRÁS de la carátula
            // (en pantalla completa los constraints son ajustados por el
            // Stack.expand, por eso allí sí se ve). Se fuerza el área a llenar
            // el hueco disponible, igual que en pantalla completa.
            return SizedBox(
              width: constraints.maxWidth.isFinite ? constraints.maxWidth : null,
              height:
                  constraints.maxHeight.isFinite ? constraints.maxHeight : null,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(child: visualizer),
                  if (art > 0)
                    ClipOval(
                      child: AlbumArtWidget(
                        key: ValueKey(audioId),
                        audioId: audioId,
                        size: art,
                        radius: art / 2,
                      ),
                    ),
                ],
              ),
            );
          }
          final artWidget = AspectRatio(
            aspectRatio: 1,
            child: AlbumArtWidget(
              key: ValueKey(audioId),
              audioId: audioId,
              size: double.infinity,
              radius: 20,
            ),
          );
          if (wide) {
            return Row(
              children: [
                artWidget,
                const SizedBox(width: 24),
                Expanded(child: visualizer),
              ],
            );
          }
          final waveHeight = (constraints.maxHeight * 0.3).clamp(40.0, 160.0);
          return Column(
            children: [
              Expanded(child: Center(child: artWidget)),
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

  /// Pantalla completa: fondo con la carátula desenfocada, la carátula y las
  /// ondas (al lado en horizontal, debajo en vertical) y controles que se
  /// ocultan solos.
  Widget _buildFullscreen(Song song, bool isPlaying, VisualizerStyle style) {
    final audioId = int.tryParse(song.id) ?? 0;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleControls,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo borroso: la carátula se decodifica muy pequeña y se estira,
          // sin que la GPU desenfoque toda la pantalla en cada fotograma.
          RepaintBoundary(
            child: AlbumArtWidget(
              key: ValueKey('bg$audioId'),
              audioId: audioId,
              size: double.infinity,
              radius: 0,
              maxPixels: 400,
              decodeWidth: 32,
            ),
          ),
          // Velo sobre la carátula desenfocada: del color del tema, para que
          // el texto de encima siempre tenga contraste (claro o oscuro).
          ColoredBox(
            color: AppTheme.bgDark.withValues(alpha: 0.68),
          ),
          SafeArea(
            child: _buildStage(
              song,
              isPlaying,
              style,
              wide: landscape,
              padding: landscape
                  ? const EdgeInsets.fromLTRB(24, 64, 24, 24)
                  : const EdgeInsets.fromLTRB(24, 72, 24, 230),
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
                    _buildHeader(song: song),
                    const Spacer(),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppTheme.bgDark.withValues(alpha: 0.68),
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MarqueeText(
                              '${song.title} · ${song.artist}',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const _ProgressBar(),
                            const _MainControls(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader({Song? song}) {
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
          if (!_fullscreen)
            ValueListenableBuilder<String>(
              valueListenable: BeatSync.status,
              builder: (_, status, __) => Text(
                status,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
            ),
          const Spacer(),
          if (_fullscreen) ...[
            if (song != null) ...[
              _FavoriteControl(song: song, onUsed: _restartHideTimer),
              const SizedBox(width: 4),
            ],
            _ControlButton(
              icon: Icons.graphic_eq_rounded,
              tooltip: 'Estilo de ondas',
              onTap: () {
                showWaveStyleSheet(context);
                _restartHideTimer();
              },
              size: 20,
            ),
            const SizedBox(width: 4),
            _ControlButton(
              icon: Icons.screen_rotation_rounded,
              tooltip: 'Cambiar entre vertical y horizontal',
              onTap: _rotate,
              size: 20,
            ),
            const SizedBox(width: 4),
            _ControlButton(
              icon: ref.watch(orientationLockProvider) == OrientationLock.auto
                  ? Icons.lock_open_rounded
                  : Icons.lock_rounded,
              tooltip:
                  ref.watch(orientationLockProvider) == OrientationLock.auto
                      ? 'Fijar esta posición'
                      : 'Volver al giro automático',
              onTap: _toggleLock,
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

  Widget _buildBottomControls(Song song) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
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
                    MarqueeText(
                      song.title,
                      style: TextStyle(
                        color: AppTheme.textPrimary,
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
                          TextStyle(color: AppTheme.textSecondary, fontSize: 15),
                    ),
                  ],
                ),
              ),
              _SongActions(song: song),
            ],
          ),
          const SizedBox(height: 8),
          const _ProgressBar(),
          const SizedBox(height: 4),
          const _MainControls(),
          const SizedBox(height: 8),
          // Barra de opciones del reproductor.
          Row(
            children: [
              _OptionButton(
                icon: Icons.graphic_eq_rounded,
                label: 'Ondas',
                onTap: () => showWaveStyleSheet(context),
              ),
              _OptionButton(
                icon: Icons.tune_rounded,
                label: 'Ecualizador',
                onTap: () => _openPage(const EqualizerScreen()),
              ),
              _OptionButton(
                icon: Icons.bedtime_outlined,
                label: 'Temporizador',
                onTap: () => showSleepTimerSheet(context),
              ),
              _OptionButton(
                icon: Icons.queue_music_rounded,
                label: 'Cola',
                onTap: () => showQueueSheet(context),
              ),
              _OptionButton(
                icon: Icons.info_outline_rounded,
                label: 'Detalles',
                onTap: () => SongDetailSheet.show(context, song),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Botón de la barra de opciones: icono con su nombre debajo.
class _OptionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppTheme.textSecondary, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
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

/// Corazón de la barra superior en pantalla completa: relleno y rojo si la
/// canción es favorita, solo contorno si no.
class _FavoriteControl extends ConsumerWidget {
  const _FavoriteControl({required this.song, required this.onUsed});

  final Song song;

  /// Reinicia la cuenta para ocultar los controles.
  final VoidCallback onUsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoriteIdsProvider.select((ids) => ids.contains(song.id)),
    );
    return _ControlButton(
      icon: isFavorite
          ? Icons.favorite_rounded
          : Icons.favorite_border_rounded,
      iconColor: isFavorite ? Colors.redAccent : null,
      tooltip: isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
      size: 20,
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(libraryProvider.notifier).toggleFavorite(song.id);
        onUsed();
      },
    );
  }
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
          color: isFavorite ? Colors.redAccent : AppTheme.textPrimary,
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
          color: AppTheme.textPrimary,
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
            inactiveTrackColor: AppTheme.textPrimary.withValues(alpha: 0.2),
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
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              Text(
                _formatDuration(duration),
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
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
    this.iconColor,
  });

  /// Color del icono cuando hay que destacarlo (p. ej. el corazón).
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final box = math.max(48.0, size + 16);
    final Color background = active
        ? AppTheme.primary.withValues(alpha: 0.28)
        : AppTheme.textPrimary.withValues(alpha: enabled ? 0.1 : 0.04);
    final Color foreground = iconColor ??
        (active
            ? AppTheme.primaryLight
            : (enabled
                ? AppTheme.textPrimary
                : AppTheme.textPrimary.withValues(alpha: 0.35)));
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
