import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/data/scanner/implementation/audio_scanner_service.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/library/custom_covers.dart';
import 'package:audi_rep/features/library/library_provider.dart';
import 'package:audi_rep/features/player/audio_handler.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:audi_rep/features/player/play_counter.dart';
import 'package:audi_rep/features/player/play_queue.dart';
import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:audi_rep/features/widget/widget_art.dart';
import 'package:audi_rep/features/widget/widget_bridge.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

export 'package:audi_rep/features/player/audio_player_state.dart';

/// Servicio que envuelve `just_audio` y el puente nativo de Android.
///
/// La UI y el visualizador solo dependen de este controlador, nunca de
/// `just_audio` ni de `MethodChannel` directamente.
///
/// El `AudioPlayer` se crea de forma diferida (al reproducir la primera
/// canción): así abrir la app no inicializa el motor de audio y los widgets
/// que solo leen el estado (mini-reproductor) no tocan plugins nativos.
class AudioPlayerService extends StateNotifier<AudioPlayerState>
    implements PlaybackControls {
  AudioPlayer? _playerInstance;
  final AudioNativeBridge _native = AudioNativeBridge();
  final List<StreamSubscription<dynamic>> _subs = [];

  final PlayQueue _queue = PlayQueue();
  final AppPreferences? _prefs;

  // Claves de preferencias.
  static const String _kShuffle = 'playback.shuffle';
  static const String _kRepeat = 'playback.repeat';
  static const String _kQueue = 'session.queue';
  static const String _kState = 'session.state';

  /// Clave del ajuste "seguir sonando ante interrupciones" (la lee main()).
  static const String keepPlayingPrefKey = 'playback.keepPlaying';

  /// true = no pausar por otras apps ni avisos del sistema.
  bool _keepPlaying;

  /// Máximo de canciones de la cola que se guardan para la próxima sesión.
  static const int _persistWindow = 500;

  /// Cada cuánto se guarda la posición mientras suena.
  static const Duration _savePositionEvery = Duration(seconds: 10);

  DateTime _lastPositionSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _completionHandled = false;
  bool _sessionRestored = false;

  final PlayCounter _playCounter = PlayCounter();

  /// Avisa cuando una canción ya cuenta como reproducida.
  void Function(String songId)? onPlayed;

  /// La pantalla del reproductor está pidiendo datos para las ondas.
  bool _visualizerWanted = false;

  /// Número de la carga pedida más recientemente. Las anteriores, al llegar su
  /// turno, ven que quedaron viejas y se descartan sin tocar el estado.
  int _loadSeq = 0;

  /// Serializa las cargas para que `setFilePath` no se solape cuando se saltan
  /// varias canciones seguidas (era lo que provocaba "No se pudo reproducir").
  Future<void> _loadChain = Future.value();

  /// La posición se emite cada 250 ms como máximo (suficiente para una barra
  /// de progreso y evita reconstruir la UI en cada frame).
  static const Duration _positionPeriod = Duration(milliseconds: 250);

  /// Si ya pasaron más de estos segundos, "anterior" reinicia la canción.
  static const Duration _restartThreshold = Duration(seconds: 3);

  AudioPlayerService({AppPreferences? prefs, bool keepPlaying = false})
      : _prefs = prefs,
        _keepPlaying = keepPlaying,
        super(AudioPlayerState(keepPlaying: keepPlaying));

  AudioPlayer get _player => _playerInstance ??= _createPlayer();

  /// Canciones de la cola actual y posición de la que suena.
  List<Song> get queueSongs => _queue.songs;
  int get queueIndex => _queue.currentIndex;

  /// Cola en el orden en que suena y posición de la actual (hoja "Cola").
  List<Song> get queuePlayOrder => _queue.playOrder;
  int get queuePosition => _queue.position;

  /// Mueve una canción pendiente dentro de la cola actual. Solo cambia la
  /// copia que se está reproduciendo, nunca la biblioteca ni las playlists.
  void moveInQueue(int from, int to) {
    if (!_queue.moveUpcoming(from, to)) return;
    _syncQueueFlags();
    unawaited(_saveQueue());
  }

  /// Reproduce la canción que está en esa posición de la cola, sin cambiar
  /// el orden de las demás.
  Future<void> playQueueAt(int position) async {
    final song = _queue.jumpTo(position);
    if (song == null) return;
    await _load(song);
  }

  /// Próximas canciones en orden de reproducción (para el widget de inicio).
  List<Song> upcomingSongs(int count) => _queue.upcoming(count);

  AudioPlayer _createPlayer() {
    // Normal: just_audio pide el foco de audio y pausa solo ante llamadas,
    // otras apps o al desconectar audífonos. Con "seguir sonando" no se pide
    // el foco (si se pidiera, Android 12+ podría silenciarnos al sonar otra
    // app) y los audífonos se vigilan desde el código nativo.
    final p = AudioPlayer(
      handleInterruptions: !_keepPlaying,
      handleAudioSessionActivation: !_keepPlaying,
    );
    unawaited(_configureSession());
    _subs.add(p
        .createPositionStream(
          minPeriod: _positionPeriod,
          maxPeriod: _positionPeriod,
        )
        .listen((pos) {
      if (mounted && !state.isStopped && pos != state.position) {
        state = state.copyWith(position: pos);
        final now = DateTime.now();
        if (state.isPlaying &&
            now.difference(_lastPositionSave) >= _savePositionEvery) {
          _lastPositionSave = now;
          _savePosition();
        }
      }
      final song = state.currentSong;
      if (song != null &&
          !state.isStopped &&
          _playCounter.update(
            songId: song.id,
            position: pos,
            duration: state.duration,
            playing: state.isPlaying,
          )) {
        onPlayed?.call(song.id);
      }
    }));
    _subs.add(p.durationStream.listen((dur) {
      // Detenido se conserva la duración para que la barra no muestre 0:00.
      if (mounted && !state.isStopped) {
        state = state.copyWith(duration: dur ?? Duration.zero);
      }
    }));
    _subs.add(p.playerStateStream.listen((ps) {
      if (!mounted) return;
      if (ps.playing != state.isPlaying) {
        state = state.copyWith(isPlaying: ps.playing);
      }
      if (ps.processingState == ProcessingState.completed) {
        // `completed` puede repetirse (p. ej. al pausar al final): se atiende
        // una sola vez hasta que el estado cambie.
        if (!_completionHandled) {
          _completionHandled = true;
          _onCompleted();
        }
      } else {
        _completionHandled = false;
      }
    }));
    // Ecualizador y visualizador se enlazan a la sesión de audio en cuanto
    // just_audio la publica (no hay que esperar a que termine la canción).
    _subs.add(p.androidAudioSessionIdStream.listen((id) {
      if (id != null) _attachNative(id);
    }));
    return p;
  }

  /// Configura la sesión como "música" y activa o quita la vigilancia de
  /// audífonos según el ajuste de interrupciones.
  Future<void> _configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      // Al pasar a "seguir sonando" hay que soltar el foco que se tuviera.
      if (_keepPlaying) await session.setActive(false);
    } catch (e) {
      debugPrint('Sesión de audio no disponible: $e');
    }
    try {
      await _native.watchBecomingNoisy(
        _keepPlaying
            ? () {
                if (mounted && state.isPlaying) unawaited(pause());
              }
            : null,
      );
    } catch (e) {
      debugPrint('No se pueden vigilar los audífonos: $e');
    }
  }

  /// Activa o desactiva "seguir sonando ante interrupciones". Es un parámetro
  /// del reproductor, así que se recrea y se retoma donde iba.
  Future<void> setKeepPlaying(bool value) async {
    if (value == _keepPlaying) return;
    _keepPlaying = value;
    unawaited(_prefs?.setString(keepPlayingPrefKey, value ? '1' : '0'));
    state = state.copyWith(keepPlaying: value);

    final old = _playerInstance;
    if (old == null) return; // aún no existe: nacerá con el valor nuevo

    final song = state.currentSong;
    final position = state.position;
    final wasPlaying = state.isPlaying;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    _playerInstance = null;
    await old.dispose();
    // Detenido: no se recarga (reaparecería la notificación); lo hará resume().
    if (song != null && mounted && !state.isStopped) {
      await _load(song, autoPlay: wasPlaying, startAt: position);
    }
  }

  Future<void> _attachNative(int sessionId) async {
    try {
      await _native.setAudioSessionId(sessionId);
      await _native.initEqualizer();
    } catch (e) {
      debugPrint('Audio nativo no disponible: $e');
    }
  }

  void _syncQueueFlags() {
    state = state.copyWith(
      hasNext: _queue.hasNext,
      shuffle: _queue.shuffle,
      repeat: _queue.repeat,
      keepPlaying: _keepPlaying,
    );
  }

  // ─── Modos de reproducción ───

  Future<void> setShuffle(bool value) async {
    _queue.setShuffle(value);
    _syncQueueFlags();
    unawaited(_prefs?.setString(_kShuffle, value ? '1' : '0'));
  }

  Future<void> toggleShuffle() => setShuffle(!_queue.shuffle);

  /// Alterna: desactivado → toda la lista → una canción → desactivado.
  Future<void> cycleRepeat() async {
    _queue.repeat = switch (_queue.repeat) {
      RepeatSetting.off => RepeatSetting.all,
      RepeatSetting.all => RepeatSetting.one,
      RepeatSetting.one => RepeatSetting.off,
    };
    _syncQueueFlags();
    unawaited(_prefs?.setString(_kRepeat, _queue.repeat.name));
  }

  /// Fin de canción: sigue la cola según el modo, o se detiene al final.
  void _onCompleted() {
    final next = _queue.onCompleted();
    if (next == null) {
      unawaited(() async {
        await _player.pause();
        await _player.seek(Duration.zero);
        if (mounted) {
          state = state.copyWith(isPlaying: false, position: Duration.zero);
        }
      }());
    } else if (identical(next, state.currentSong)) {
      // Repetir una canción: no hace falta volver a cargar el archivo.
      unawaited(() async {
        await _player.seek(Duration.zero);
        unawaited(_player.play());
      }());
    } else {
      unawaited(_load(next));
    }
  }

  /// Reproduce una sola canción (la cola pasa a ser solo esa canción).
  Future<void> play(Song song) async {
    _queue.setSongs([song], 0);
    await _load(song);
  }

  /// Reproduce una lista de canciones desde un índice; "siguiente" y
  /// "anterior" se mueven dentro de esa lista (en orden o aleatorio).
  Future<void> playSongFromQueue(List<Song> songs, int index) async {
    if (index < 0 || index >= songs.length) return;
    _queue.setSongs(songs, index);
    final song = _queue.current;
    if (song != null) await _load(song);
  }

  /// Agrega [songs] al final de la cola actual. No interrumpe lo que suena;
  /// si no hay nada en cola, empieza por la primera agregada.
  Future<int> enqueue(List<Song> songs) async {
    if (songs.isEmpty) return 0;
    final wasEmpty = _queue.isEmpty;
    final added = _queue.enqueue(songs);
    _syncQueueFlags();
    unawaited(_saveQueue());
    if (wasEmpty) {
      final first = _queue.current;
      if (first != null) await _load(first);
    }
    return added;
  }

  /// Carga una canción desde un archivo local. Devuelve false si falló.
  ///
  /// Con [autoPlay] en false la deja lista y en pausa (restaurar sesión).
  ///
  /// Las cargas se encadenan y la más reciente pisa a las anteriores: así, al
  /// saltar canciones seguidas, solo se carga la última y ninguna cancelada
  /// deja el aviso de "No se pudo reproducir".
  Future<bool> _load(
    Song song, {
    bool autoPlay = true,
    Duration? startAt,
  }) {
    final seq = ++_loadSeq;
    final run = _loadChain.then(
      (_) => _performLoad(song, seq, autoPlay: autoPlay, startAt: startAt),
    );
    // La cadena nunca se rompe: un fallo no debe frenar la siguiente carga.
    _loadChain = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<bool> _performLoad(
    Song song,
    int seq, {
    bool autoPlay = true,
    Duration? startAt,
  }) async {
    // Llegó una carga más reciente mientras esta esperaba su turno: no interesa.
    if (seq != _loadSeq) return false;

    state = state.copyWith(clearError: true);
    try {
      if (!await File(song.data).exists()) {
        throw const FileSystemException('El archivo ya no existe');
      }
      if (seq != _loadSeq) return false; // cambió mientras comprobábamos
      await _player.setFilePath(song.data, initialPosition: startAt);
    } catch (e) {
      debugPrint('No se pudo cargar "${song.title}": $e');
      // Solo la carga vigente puede avisar; una descartada se calla.
      if (seq == _loadSeq) {
        state = state.copyWith(
          errorMessage: 'No se pudo reproducir "${song.title}"',
        );
      }
      return false;
    }

    if (seq != _loadSeq) return false;

    state = state.copyWith(
      currentSong: song,
      isPlaying: autoPlay,
      isStopped: false,
      position: startAt ?? Duration.zero,
    );
    _syncQueueFlags();
    unawaited(_saveQueue());
    if (autoPlay) {
      // OJO: el Future de play() solo se completa cuando la reproducción
      // termina o se pausa. No se espera, o el resto del método tardaría
      // toda la duración de la canción.
      unawaited(_player.play());
      // De fondo: el ritmo de esta canción queda analizado y guardado para
      // que el visualizador no tenga que esperar nada al abrirla.
      unawaited(_preheatRhythm(song));
    }
    return true;
  }

  /// Analiza el ritmo de la canción que empieza a sonar, sin que se note.
  ///
  /// Solo si el usuario ha usado el visualizador alguna vez: si nunca lo
  /// abre, no merece la pena decodificar el archivo. El resultado se guarda
  /// en la base de datos, así que cada canción se analiza una sola vez en su
  /// vida (al cambiar de canción, el análisis anterior se cancela).
  Future<void> _preheatRhythm(Song song) async {
    final prefs = _prefs;
    if (prefs == null || song.data.isEmpty) return;
    // Ajuste A/B «solo en vivo»: sin análisis no hay nada que precalentar.
    if (await BeatSync.isLiveOnly()) return;
    if (await prefs.getBool(BeatSync.usedPrefKey) != true) return;
    await BeatSync.follow(song.id, song.data);
  }

  /// Canción anterior: si ya avanzó más de 3 s (o es la primera), reinicia.
  @override
  Future<void> previous() async {
    if (state.currentSong == null) return;
    if (state.position > _restartThreshold) {
      await seek(Duration.zero);
      return;
    }
    final previous = _queue.previous();
    if (previous == null) {
      await seek(Duration.zero);
      return;
    }
    await _load(previous);
  }

  /// Canción siguiente en la cola (no hace nada en la última sin repetir).
  @override
  Future<void> next() async {
    final next = _queue.next();
    if (next == null) return;
    await _load(next);
  }

  // ─── Última sesión ───

  /// Recuerda la cola (una ventana alrededor de la canción actual).
  Future<void> _saveQueue() async {
    final prefs = _prefs;
    final current = _queue.current;
    if (prefs == null || current == null) return;
    // Se guarda en el orden en que suena (aleatorio y cambios a mano).
    final songs = _queue.playOrder;
    var start = 0;
    var end = songs.length;
    if (songs.length > _persistWindow) {
      start = (_queue.position - _persistWindow ~/ 2)
          .clamp(0, songs.length - _persistWindow)
          .toInt();
      end = start + _persistWindow;
    }
    await prefs.setString(
      _kQueue,
      jsonEncode([for (var i = start; i < end; i++) songs[i].id]),
    );
    await prefs.setString(
      _kState,
      jsonEncode({
        'id': current.id,
        // Antes se guardaba 0 y se perdía el punto al restaurar o encolar.
        'ms': state.currentSong?.id == current.id
            ? state.position.inMilliseconds
            : 0,
      }),
    );
  }

  void _savePosition() {
    final prefs = _prefs;
    final song = state.currentSong;
    if (prefs == null || song == null) return;
    unawaited(prefs.setString(
      _kState,
      jsonEncode({'id': song.id, 'ms': state.position.inMilliseconds}),
    ));
  }

  /// Al abrir la app: recupera modos (aleatorio/repetir) y deja lista, en
  /// pausa, la última canción en el punto donde se quedó.
  Future<void> restoreLastSession(List<Song> library) async {
    final prefs = _prefs;
    if (prefs == null || _sessionRestored || library.isEmpty) return;
    _sessionRestored = true;
    try {
      _queue.setShuffle(await prefs.getString(_kShuffle) == '1');
      final repeatName = await prefs.getString(_kRepeat);
      _queue.repeat = RepeatSetting.values.firstWhere(
        (r) => r.name == repeatName,
        orElse: () => RepeatSetting.off,
      );
      _syncQueueFlags();

      if (state.currentSong != null) return; // ya hay algo sonando
      final rawQueue = await prefs.getString(_kQueue);
      final rawState = await prefs.getString(_kState);
      if (rawQueue == null || rawState == null) return;

      final ids = (jsonDecode(rawQueue) as List).cast<String>();
      final info = jsonDecode(rawState) as Map<String, dynamic>;
      final byId = {for (final s in library) s.id: s};
      final songs = [
        for (final id in ids)
          if (byId[id] != null) byId[id]!,
      ];
      final index = songs.indexWhere((s) => s.id == info['id']);
      if (index < 0) return;

      _queue.restore(songs, index); // ya viene en orden de reproducción
      final ok = await _load(
        songs[index],
        autoPlay: false,
        startAt: Duration(milliseconds: (info['ms'] as num?)?.toInt() ?? 0),
      );
      if (!ok) state = state.copyWith(clearError: true); // sin avisos al abrir
    } catch (e) {
      debugPrint('No se pudo restaurar la sesión: $e');
    }
  }

  /// Reanuda (también lo pide el sistema: notificación, audífonos).
  @override
  Future<void> resume() async {
    final song = state.currentSong;
    if (song == null) return;
    if (state.isStopped) {
      // Tras detener se vuelve a cargar el archivo en el punto guardado.
      final ok = await _load(song, startAt: state.position);
      if (ok && _visualizerWanted) await startVisualizer();
      return;
    }
    // No se espera: el Future de play() termina al pausar o acabar.
    unawaited(_player.play());
    state = state.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    if (state.currentSong == null) return;
    await _player.pause();
    state = state.copyWith(isPlaying: false);
    _savePosition();
  }

  /// Pausa / reanuda.
  Future<void> toggle() => state.isPlaying ? pause() : resume();

  /// Busca a una posición.
  @override
  Future<void> seek(Duration position) async {
    // Detenido no hay nada cargado: solo se mueve el punto de reanudación.
    if (!state.isStopped) await _player.seek(position);
    // Actualiza al instante para que la barra responda sin esperar el tick.
    state = state.copyWith(position: position);
  }

  /// Detiene la reproducción y cierra la notificación, sin olvidar la canción,
  /// la posición ni la cola: el botón de play las retoma.
  @override
  Future<void> stop() async {
    if (state.currentSong == null) return;
    final position = state.position;
    // Se marca ANTES de parar el motor, para ignorar lo que emita al apagarse.
    state = state.copyWith(
      isPlaying: false,
      isStopped: true,
      position: position,
    );
    await _playerInstance?.stop();
    await _releaseVisualizer();
    _savePosition(); // para retomarla al volver a abrir la app
  }

  /// Inicia el visualizador (llamar desde la pantalla de ondas).
  Future<void> startVisualizer() async {
    _visualizerWanted = true;
    try {
      await _native.startVisualizer();
    } catch (e) {
      debugPrint('Visualizador no disponible: $e');
    }
  }

  /// Detiene el visualizador.
  Future<void> stopVisualizer() async {
    _visualizerWanted = false;
    await _releaseVisualizer();
  }

  Future<void> _releaseVisualizer() async {
    try {
      await _native.stopVisualizer();
    } catch (_) {}
  }

  /// Posición al instante (el estado solo se actualiza cada 250 ms).
  Duration get livePosition => _playerInstance?.position ?? Duration.zero;

  /// Stream de datos FFT listo para pintar en `CustomPainter`.
  Stream<List<double>> get visualizerStream => _native.visualizerStream;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _native.dispose();
    _playerInstance?.dispose();
    super.dispose();
  }
}

final audioPlayerServiceProvider =
    StateNotifierProvider<AudioPlayerService, AudioPlayerState>((ref) {
  final handler = ref.read(audioHandlerProvider);
  final prefs = ref.read(appPreferencesProvider);
  final service = AudioPlayerService(
    prefs: prefs,
    keepPlaying: ref.read(initialKeepPlayingProvider),
  );
  service.onPlayed =
      (id) => ref.read(libraryProvider.notifier).incrementPlayCount(id);
  // Golpes guardados en disco: lo comparten el visualizador (al abrirla) y el
  // precalentamiento del reproductor (al empezar a sonar cada canción).
  BeatSync.store = ref.read(beatStoreProvider);
  // Ajuste A/B «solo en vivo»: se consulta en cada follow (barato: la
  // preferencia queda cacheada en RAM), así el cambio actúa al momento.
  BeatSync.liveOnlyPref =
      () async => await prefs.getBool(BeatSync.liveOnlyPrefKey) ?? false;
  if (handler != null) {
    // Notificación y pantalla de bloqueo: reciben cada cambio de estado y
    // devuelven sus botones al reproductor. La carátula propia del usuario se
    // le pasa como consulta para que la notificación la muestre igual que la
    // lista (si no, solo salía la incrustada en el archivo).
    handler.attach(
      service,
      customCover: (id) => ref.read(customCoversProvider)[id],
      // Corazón de la notificación: pasa por el mismo notificador que el
      // corazón del reproductor para que la lista de favoritos y la UI se
      // actualicen al instante.
      toggleFavorite: (id) =>
          ref.read(libraryProvider.notifier).toggleFavorite(id),
      isFavorite: (id) => ref.read(favoriteIdsProvider).contains(id),
      toggleShuffle: service.toggleShuffle,
      playAt: service.playQueueAt,
    );
    final removeListener =
        service.addListener(handler.publish, fireImmediately: false);
    // Widgets de pantalla de inicio: reciben canción, carátula y cola.
    final bridge = WidgetBridge.instance;
    bridge.isFavorite = (id) => ref.read(favoriteIdsProvider).contains(id);
    bridge.artPath = (song) =>
        widgetArtPath(song, ref.read(customCoversProvider)[song.id]);
    ref.listen(customCoversProvider, (_, __) => bridge.reloadArt());
    // El favorito y el tema cambian sin que cambie el reproductor: hay que
    // redibujar la notificación y los widgets.
    ref.listen(favoriteIdsProvider, (_, __) {
      handler.refreshControls();
      bridge.refresh();
    });
    ref.listen(paletteProvider, (_, __) => bridge.scheduleRefresh());
    ref.listen(themeModeProvider, (_, __) => bridge.scheduleRefresh());
    final removeWidgetListener = service.addListener(
      (s) => bridge.sync(
        s,
        service.upcomingSongs(WidgetBridge.upcomingCount),
        queue: service.queuePlayOrder,
        position: service.queuePosition,
      ),
      fireImmediately: false,
    );
    ref.onDispose(() {
      removeListener();
      removeWidgetListener();
      bridge.detach();
      handler.detach();
    });
  }
  return service;
});
