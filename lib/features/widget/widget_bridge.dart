import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_handler.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Puente entre el reproductor y los widgets de pantalla de inicio.
///
/// Copia el estado (canción, carátula, cola y estilo de onda) a las
/// preferencias que lee el `AppWidgetProvider` nativo y pide un redibujado.
/// La posición solo se empuja al cambiar de canción/estado o cada 15 s:
/// actualizar el widget en cada tick de 250 ms gastaría batería.
///
/// Todos los métodos tragan sus errores: si `home_widget` no está disponible
/// (pruebas, plataforma sin soporte), los widgets simplemente no se actualizan.
class WidgetBridge {
  WidgetBridge._();

  static final WidgetBridge instance = WidgetBridge._();

  /// Clase nativa que recibe las actualizaciones.
  static const String providerName =
      'com.example.audi_rep.widget.AudiRepWidgetProvider';

  // Claves leídas por `AudiRepWidgetProvider` (todas String).
  static const kId = 'widget.song.id';
  static const kTitle = 'widget.song.title';
  static const kArtist = 'widget.song.artist';
  static const kAlbum = 'widget.song.album';
  static const kArt = 'widget.song.art';
  static const kPlaying = 'widget.song.playing';
  static const kHasNext = 'widget.song.hasNext';
  static const kPositionMs = 'widget.song.positionMs';
  static const kDurationMs = 'widget.song.durationMs';
  static const kQueue = 'widget.queue';
  static const kQueueCount = 'widget.queue.count';
  static const kStyle = 'widget.style';

  /// Cuántas canciones de "A continuación" se envían al widget W1.
  static const int upcomingCount = 3;

  /// Cadencia mínima entre redibujados por progreso.
  static const Duration _positionInterval = Duration(seconds: 15);

  String? _lastId;
  String? _lastPlaying;
  String? _lastHasNext;
  String? _lastQueue;
  DateTime _lastPush = DateTime.fromMillisecondsSinceEpoch(0);
  StreamSubscription<MediaItem?>? _artSub;
  String? _lastArtSource;

  /// Actualiza los datos del widget con el estado actual del reproductor.
  /// [upcoming] son las próximas canciones en orden de reproducción.
  void sync(AudioPlayerState state, List<Song> upcoming) {
    try {
      final song = state.currentSong;
      final payload = buildPayload(state, upcoming);
      final changed = song?.id != _lastId ||
          payload[kPlaying] != _lastPlaying ||
          payload[kHasNext] != _lastHasNext ||
          payload[kQueue] != _lastQueue;
      final now = DateTime.now();
      // Sin canción solo hace falta redibujar cuando algo cambió; con música
      // en marcha el progreso se actualiza cada 15 s (nunca en pausa).
      final positionDue =
          song != null && state.isPlaying &&
          now.difference(_lastPush) >= _positionInterval;
      if (!changed && !positionDue) return;
      _lastPush = now;
      _lastId = song?.id;
      _lastPlaying = payload[kPlaying];
      _lastHasNext = payload[kHasNext];
      _lastQueue = payload[kQueue];
      unawaited(_push(payload, hasSong: payload.isNotEmpty));
    } catch (e) {
      debugPrint('Widget no actualizado: $e');
    }
  }

  /// Cadena de datos que lee el widget. Sin canción no lleva `kId` (el nativo
  /// muestra el estado vacío).
  @visibleForTesting
  static Map<String, String> buildPayload(
    AudioPlayerState state,
    List<Song> upcoming,
  ) {
    final song = state.currentSong;
    // Detenido: sin servicio de audio los botones del widget no responden,
    // así que se muestra vacío (tocarlo abre la app).
    if (song == null || state.isStopped) return const {};
    return {
      kId: song.id,
      kTitle: song.title,
      kArtist: song.artist,
      kAlbum: song.album ?? '',
      kPlaying: state.isPlaying ? '1' : '0',
      kHasNext: state.hasNext ? '1' : '0',
      kPositionMs: state.position.inMilliseconds.toString(),
      kDurationMs: state.duration.inMilliseconds.toString(),
      kQueue: jsonEncode([
        for (final s in upcoming) {'t': s.title, 'a': s.artist},
      ]),
      kQueueCount: upcoming.length.toString(),
    };
  }

  Future<void> _push(
    Map<String, String> payload, {
    required bool hasSong,
  }) async {
    try {
      // Sin canción se borra el id: el widget nativo pasa al estado vacío.
      await HomeWidget.saveWidgetData<String>(kId, hasSong ? payload[kId] : null);
      for (final entry in payload.entries) {
        if (entry.key == kId) continue;
        await HomeWidget.saveWidgetData<String>(entry.key, entry.value);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: providerName);
    } catch (e) {
      debugPrint('Widget no actualizado: $e');
    }
  }

  /// Escucha la carátula que publica `audio_service` (la misma que la
  /// notificación) y guarda una copia para el widget.
  void attachHandler(AudiRepAudioHandler? handler) {
    _artSub?.cancel();
    _artSub = null;
    if (handler == null) return;
    _artSub = handler.mediaItem.listen(
      _onMediaItem,
      onError: (Object e) => debugPrint('Carátula del widget: $e'),
    );
    final current = handler.mediaItem.value;
    if (current != null) unawaited(_onMediaItem(current));
  }

  void detach() {
    unawaited(_artSub?.cancel());
    _artSub = null;
  }

  Future<void> _onMediaItem(MediaItem? item) async {
    try {
      // La ruta la publica audio_handler en extras['artCacheFile'] (el
      // artUri ahora es el content:// de MediaStore que usa One UI para el
      // fondo de la notificación; ver _loadArt). Se acepta también un
      // artUri file:// por si acaso.
      final extras = item?.extras;
      final fromExtras = extras?['artCacheFile'];
      final uri = item?.artUri;
      final source = fromExtras is String
          ? fromExtras
          : (uri?.scheme == 'file' ? uri!.toFilePath() : null);
      if (source == null) return;
      if (source == _lastArtSource) return;
      final src = File(source);
      if (!await src.exists()) return;

      // Copia propia con nombre estable: la carátula de la notificación se
      // poda (se conservan 15) y el widget no debe quedarse sin imagen.
      final dir = await getTemporaryDirectory();
      final dst = File(p.join(dir.path, 'widget_art_${p.basename(source)}'));
      if (p.basename(dst.path) != p.basename(src.path)) {
        await src.copy(dst.path);
      }
      _lastArtSource = source;
      await HomeWidget.saveWidgetData<String>(kArt, dst.path);
      await _pruneArtCache(dir);
    } catch (e) {
      debugPrint('Carátula del widget no guardada: $e');
    }
  }

  static const int _maxArtFiles = 4;

  Future<void> _pruneArtCache(Directory dir) async {
    try {
      final files = <File>[
        await for (final e in dir.list())
          if (e is File && p.basename(e.path).startsWith('widget_art_')) e,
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

  /// Guarda el estilo de onda elegido (lo lee el widget W2, Fase 2).
  void setStyle(String name) {
    unawaited(
      HomeWidget.saveWidgetData<String>(kStyle, name).catchError((Object e) {
        debugPrint('Estilo del widget no guardado: $e');
        return false;
      }),
    );
  }
}
