import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/play_queue.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// Estado de reproducción expuesto a la UI y al visualizador.
class AudioPlayerState {
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final Song? currentSong;

  /// Hay una canción siguiente en la cola actual.
  final bool hasNext;

  /// Reproducción aleatoria activada.
  final bool shuffle;

  /// Modo de repetición (desactivado, toda la lista o una canción).
  final RepeatSetting repeat;

  /// Último error de reproducción (archivo faltante, formato no soportado...).
  final String? errorMessage;

  const AudioPlayerState({
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentSong,
    this.hasNext = false,
    this.shuffle = false,
    this.repeat = RepeatSetting.off,
    this.errorMessage,
  });

  AudioPlayerState copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    Song? currentSong,
    bool? hasNext,
    bool? shuffle,
    RepeatSetting? repeat,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentSong: currentSong ?? this.currentSong,
      hasNext: hasNext ?? this.hasNext,
      shuffle: shuffle ?? this.shuffle,
      repeat: repeat ?? this.repeat,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Servicio que envuelve `just_audio` y el puente nativo de Android.
///
/// La UI y el visualizador solo dependen de este controlador, nunca de
/// `just_audio` ni de `MethodChannel` directamente.
///
/// El `AudioPlayer` se crea de forma diferida (al reproducir la primera
/// canción): así abrir la app no inicializa el motor de audio y los widgets
/// que solo leen el estado (mini-reproductor) no tocan plugins nativos.
class AudioPlayerService extends StateNotifier<AudioPlayerState> {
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

  /// Máximo de canciones de la cola que se guardan para la próxima sesión.
  static const int _persistWindow = 500;

  /// Cada cuánto se guarda la posición mientras suena.
  static const Duration _savePositionEvery = Duration(seconds: 10);

  DateTime _lastPositionSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _completionHandled = false;
  bool _sessionRestored = false;

  /// La posición se emite cada 250 ms como máximo (suficiente para una barra
  /// de progreso y evita reconstruir la UI en cada frame).
  static const Duration _positionPeriod = Duration(milliseconds: 250);

  /// Si ya pasaron más de estos segundos, "anterior" reinicia la canción.
  static const Duration _restartThreshold = Duration(seconds: 3);

  AudioPlayerService({AppPreferences? prefs})
      : _prefs = prefs,
        super(const AudioPlayerState());

  AudioPlayer get _player => _playerInstance ??= _createPlayer();

  AudioPlayer _createPlayer() {
    final p = AudioPlayer();
    _subs.add(p
        .createPositionStream(
          minPeriod: _positionPeriod,
          maxPeriod: _positionPeriod,
        )
        .listen((pos) {
      if (mounted && pos != state.position) {
        state = state.copyWith(position: pos);
        final now = DateTime.now();
        if (state.isPlaying &&
            now.difference(_lastPositionSave) >= _savePositionEvery) {
          _lastPositionSave = now;
          _savePosition();
        }
      }
    }));
    _subs.add(p.durationStream.listen((dur) {
      if (mounted) state = state.copyWith(duration: dur ?? Duration.zero);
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

  /// Carga una canción desde un archivo local. Devuelve false si falló.
  ///
  /// Con [autoPlay] en false la deja lista y en pausa (restaurar sesión).
  Future<bool> _load(
    Song song, {
    bool autoPlay = true,
    Duration? startAt,
  }) async {
    state = state.copyWith(clearError: true);
    try {
      if (!await File(song.data).exists()) {
        throw const FileSystemException('El archivo ya no existe');
      }
      await _player.setFilePath(song.data, initialPosition: startAt);
    } catch (e) {
      debugPrint('No se pudo cargar "${song.title}": $e');
      state = state.copyWith(
        errorMessage: 'No se pudo reproducir "${song.title}"',
      );
      return false;
    }

    state = state.copyWith(
      currentSong: song,
      isPlaying: autoPlay,
      position: startAt ?? Duration.zero,
    );
    _syncQueueFlags();
    unawaited(_saveQueue());
    if (autoPlay) {
      // OJO: el Future de play() solo se completa cuando la reproducción
      // termina o se pausa. No se espera, o el resto del método tardaría
      // toda la duración de la canción.
      unawaited(_player.play());
    }
    return true;
  }

  /// Canción anterior: si ya avanzó más de 3 s (o es la primera), reinicia.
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
    final songs = _queue.songs;
    var start = 0;
    var end = songs.length;
    if (songs.length > _persistWindow) {
      start = (_queue.currentIndex - _persistWindow ~/ 2)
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
      jsonEncode({'id': current.id, 'ms': 0}),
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

      _queue.setSongs(songs, index);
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

  /// Pausa / reanuda.
  Future<void> toggle() async {
    if (state.currentSong == null) return;
    if (_player.playing) {
      await _player.pause();
      _savePosition();
    } else {
      unawaited(_player.play());
    }
    state = state.copyWith(isPlaying: _player.playing);
  }

  /// Busca a una posición.
  Future<void> seek(Duration position) async {
    await _player.seek(position);
    // Actualiza al instante para que la barra responda sin esperar el tick.
    state = state.copyWith(position: position);
  }

  /// Detiene todo y cierra el visualizador.
  Future<void> stop() async {
    await _playerInstance?.stop();
    await stopVisualizer();
    _queue.clear();
    state = const AudioPlayerState();
    _syncQueueFlags();
  }

  /// Inicia el visualizador (llamar desde la pantalla de ondas).
  Future<void> startVisualizer() async {
    try {
      await _native.startVisualizer();
    } catch (e) {
      debugPrint('Visualizador no disponible: $e');
    }
  }

  /// Detiene el visualizador.
  Future<void> stopVisualizer() async {
    try {
      await _native.stopVisualizer();
    } catch (_) {}
  }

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
  return AudioPlayerService(prefs: ref.read(appPreferencesProvider));
});
