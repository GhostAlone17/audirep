import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audi_rep/data/local/album_art_service.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Lo que el sistema (notificación, pantalla de bloqueo, botones de audífonos
/// o Bluetooth) puede pedirle al reproductor.
abstract interface class PlaybackControls {
  Future<void> resume();
  Future<void> pause();
  Future<void> stop();
  Future<void> next();
  Future<void> previous();
  Future<void> seek(Duration position);
}

/// Puente entre el reproductor de la app y `audio_service`.
///
/// Publica la canción y el estado para que Android muestre la notificación y
/// los controles de la pantalla de bloqueo, y mantenga el servicio en primer
/// plano mientras suena. Los botones del sistema se reenvían al reproductor.
class AudiRepAudioHandler extends BaseAudioHandler {
  PlaybackControls? _controls;

  /// Consulta la carátula propia del usuario para una canción (null si no la
  /// tiene). La pasa `audioPlayerServiceProvider` para que la notificación
  /// muestre lo mismo que la lista.
  String? Function(String songId)? _customCover;

  // Lo último publicado, para no avisar al sistema en cada tick de posición.
  String? _publishedSongId;
  Duration? _publishedDuration;
  bool? _publishedPlaying;
  bool? _publishedHasNext;
  Duration _lastPosition = Duration.zero;
  DateTime _lastPositionTime = DateTime.now();
  int _artGeneration = 0;

  /// Diferencia máxima entre la posición real y la que el sistema calcula por
  /// su cuenta antes de considerar que hubo un salto.
  static const Duration _seekTolerance = Duration(milliseconds: 1500);

  /// Carátulas que se conservan en la caché para la notificación.
  static const int _maxArtFiles = 15;

  /// Inicia `audio_service`. Si falla o tarda demasiado devuelve null y la app
  /// funciona igual, solo sin notificación ni segundo plano.
  static Future<AudiRepAudioHandler?> start() async {
    try {
      return await AudioService.init<AudiRepAudioHandler>(
        builder: AudiRepAudioHandler.new,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.example.audi_rep.audio',
          androidNotificationChannelName: 'Reproducción de AudiRep',
          androidNotificationIcon: 'drawable/ic_stat_audirep',
        ),
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('audio_service no disponible: $e');
      return null;
    }
  }

  void attach(
    PlaybackControls controls, {
    String? Function(String songId)? customCover,
  }) {
    _controls = controls;
    _customCover = customCover;
  }

  void detach() {
    _controls = null;
    _customCover = null;
  }

  // ─── Órdenes que llegan del sistema ───

  @override
  Future<void> play() async => _controls?.resume();

  @override
  Future<void> pause() async => _controls?.pause();

  @override
  Future<void> stop() async => _controls?.stop();

  @override
  Future<void> skipToNext() async => _controls?.next();

  @override
  Future<void> skipToPrevious() async => _controls?.previous();

  @override
  Future<void> seek(Duration position) async => _controls?.seek(position);

  // ─── Estado que va hacia el sistema ───

  /// Se llama con cada cambio del estado del reproductor.
  void publish(AudioPlayerState s) {
    final song = s.currentSong;
    if (song == null) {
      _publishIdle();
      return;
    }

    final duration = s.duration > Duration.zero
        ? s.duration
        : Duration(milliseconds: song.durationMs);
    final songChanged = song.id != _publishedSongId;

    if (songChanged || duration != _publishedDuration) {
      _publishedSongId = song.id;
      _publishedDuration = duration;
      mediaItem.add(
        MediaItem(
          id: song.id,
          title: song.title,
          artist: song.artist,
          album: song.album,
          duration: duration,
          // La carátula llega después; si solo cambió la duración, se conserva.
          artUri: songChanged ? null : mediaItem.value?.artUri,
          extras: songChanged ? null : mediaItem.value?.extras,
        ),
      );
      if (songChanged) unawaited(_loadArt(song));
    }

    final now = DateTime.now();
    final expected = _lastPosition +
        (_publishedPlaying == true
            ? now.difference(_lastPositionTime)
            : Duration.zero);
    final jumped = (s.position - expected).abs() > _seekTolerance;

    if (songChanged ||
        jumped ||
        s.isPlaying != _publishedPlaying ||
        s.hasNext != _publishedHasNext) {
      _publishedPlaying = s.isPlaying;
      _publishedHasNext = s.hasNext;
      _lastPosition = s.position;
      _lastPositionTime = now;
      playbackState.add(_buildState(s));
    }
  }

  PlaybackState _buildState(AudioPlayerState s) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        s.isPlaying ? MediaControl.pause : MediaControl.play,
        if (s.hasNext) MediaControl.skipToNext,
        MediaControl.stop,
      ],
      // Para la barra de la notificación y los botones de audífonos.
      systemActions: const {
        MediaAction.seek,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
      },
      androidCompactActionIndices: s.hasNext ? const [0, 1, 2] : const [0, 1],
      processingState: AudioProcessingState.ready,
      playing: s.isPlaying,
      updatePosition: s.position,
    );
  }

  void _publishIdle() {
    if (_publishedSongId == null) return;
    _publishedSongId = null;
    _publishedDuration = null;
    _publishedPlaying = null;
    _publishedHasNext = null;
    _artGeneration++;
    // `idle` hace que audio_service cierre el servicio y la notificación.
    playbackState.add(PlaybackState());
    mediaItem.add(null);
  }

  // ─── Carátula de la notificación ───

  Future<void> _loadArt(Song song) async {
    final generation = ++_artGeneration;
    try {
      final id = int.tryParse(song.id);
      if (id == null) return;

      // Primero la carátula que eligió el usuario (misma prioridad que en la
      // lista); si no tiene, la incrustada en el archivo.
      Uint8List? bytes;
      String? customPath;
      try {
        customPath = _customCover?.call(song.id);
      } catch (_) {
        customPath = null; // el ámbito de Riverpod ya se cerró
      }
      if (customPath != null && customPath.isNotEmpty) {
        final custom = File(customPath);
        if (await custom.exists()) bytes = await custom.readAsBytes();
      }
      // 1200 px, igual que el reproductor: la notificación estira la imagen a
      // todo el ancho, y con 400 px (lo que se pedía antes) se veía pixelada.
      // `AlbumArtService` solo reduce si la original supera ese lado.
      bytes ??= await AlbumArtService.instance.artwork(id, 1200);
      if (bytes == null || generation != _artGeneration) return;

      // Normaliza a 1200 px: la carátula propia que eligió el usuario puede
      // ser una foto enorme y decodificarla entera saturaría la memoria de la
      // notificación; la incrustada ya viene a 1200 y aquí solo se comprueba.
      final normalized = await AlbumArtService.instance.normalize(bytes, 1200);
      if (normalized != null && normalized.isNotEmpty) bytes = normalized;
      if (generation != _artGeneration) return;

      final dir = await getTemporaryDirectory();
      // Nombre con la huella del CONTENIDO: Android cachea el bitmap por URI,
      // así que si la ruta fuera siempre la misma seguiría mostrando la
      // miniatura vieja (400 px) aunque el archivo cambie. Si cambia la
      // imagen cambia la ruta y se decodifica de nuevo; las viejas las
      // quita _pruneArtCache.
      final file = File(
        p.join(dir.path, 'notif_art_${song.id}_${_contentHash(bytes)}.jpg'),
      );
      // Se reescribe siempre: la carátula propia puede haber cambiado.
      await file.writeAsBytes(bytes, flush: true);
      unawaited(_pruneArtCache(dir));

      if (generation != _artGeneration) return;

      final current = mediaItem.value;
      if (current != null && current.id == song.id) {
        // La carátula se pasa por `extras['artCacheFile']` y NO por `artUri`:
        // con un `artUri` file://, One UI (Samsung) pinta el fondo de la
        // tarjeta con su propio reescalado de esa URI privada y se queda con
        // una copia de ~200 px (el fondo sale borroso/pixelado, aunque el
        // icono pequeño, que va en el bitmap de la sesión, salga nítido).
        // Sin `iconUri` en la descripción, One UI usa el bitmap completo de
        // la sesión (ALBUM_ART/DISPLAY_ICON). `artCacheFile` es el mismo
        // campo interno que audio_service usa para file:///https://, así que
        // el bitmap llega entero igual que antes.
        mediaItem.add(current.copyWith(
          extras: <String, dynamic>{'artCacheFile': file.path},
        ));
      }
    } catch (e) {
      debugPrint('Sin carátula para la notificación: $e');
    }
  }

  /// Huella barata del contenido (FNV-1a de 32 bits) para nombrar el archivo
  /// de la carátula: si cambia la imagen cambia la ruta (ver _loadArt).
  static String _contentHash(Uint8List bytes) {
    var hash = 0x811C9DC5;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16);
  }

  Future<void> _pruneArtCache(Directory dir) async {
    try {
      final files = <File>[
        await for (final e in dir.list())
          if (e is File && p.basename(e.path).startsWith('notif_art_')) e,
      ];
      if (files.length <= _maxArtFiles) return;
      files.sort(
        (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
      );
      for (final old in files.skip(_maxArtFiles)) {
        await old.delete();
      }
    } catch (_) {
      // Limpiar la caché no es crítico.
    }
  }
}

/// El manejador activo (null en pruebas o si `audio_service` no inició).
/// `main()` lo reemplaza con el real.
final audioHandlerProvider = Provider<AudiRepAudioHandler?>((ref) => null);

/// Valor guardado de "seguir sonando ante interrupciones", leído en `main()`.
final initialKeepPlayingProvider = Provider<bool>((ref) => false);
