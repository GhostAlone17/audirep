import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_handler.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Brightness, Color, Colors, ThemeData;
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
  static const String wavesProviderName =
      'com.example.audi_rep.widget.AudiRepWavesWidgetProvider';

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
  static const kFavorite = 'widget.song.favorite';
  static const kShuffle = 'widget.song.shuffle';
  static const kPositionAt = 'widget.song.positionAt';
  static const kArtId = 'widget.song.artId';
  static const kColorPrefix = 'widget.color.';

  /// Diferencia de posición que delata un salto en la barra.
  static const Duration _jump = Duration(seconds: 3);

  /// Cuántas canciones de "A continuación" se envían al widget W1.
  static const int upcomingCount = 3;

  /// Cadencia mínima entre redibujados por progreso.
  static const Duration _positionInterval = Duration(seconds: 15);

  /// Dice si una canción es favorita. La pone el reproductor.
  bool Function(String songId)? isFavorite;

  AudioPlayerState? _lastState;
  List<Song> _lastUpcoming = const [];
  String? _lastSignature;
  DateTime _lastPush = DateTime.fromMillisecondsSinceEpoch(0);
  Duration _lastPosition = Duration.zero;
  bool _wasPlaying = false;
  Future<void> _pending = Future.value();
  Timer? _themeTimer;
  StreamSubscription<MediaItem?>? _artSub;
  String? _lastArtSource;

  /// Actualiza los datos del widget con el estado actual del reproductor.
  /// [upcoming] son las próximas canciones en orden de reproducción.
  void sync(AudioPlayerState state, List<Song> upcoming) {
    try {
      _lastState = state;
      _lastUpcoming = upcoming;
      final now = DateTime.now();
      final song = state.currentSong;
      final payload = buildPayload(
        state,
        upcoming,
        favorite: song != null && (isFavorite?.call(song.id) ?? false),
        now: now,
      );
      final colors = themeColors();
      // Todo lo que obliga a redibujar, menos el avance normal del tiempo.
      final signature = jsonEncode([
        for (final e in payload.entries)
          if (e.key != kPositionMs && e.key != kPositionAt) e.value,
        ...colors.values,
      ]);
      final elapsed = now.difference(_lastPush);
      final expected = _lastPosition + (_wasPlaying ? elapsed : Duration.zero);
      final jumped = (state.position - expected).abs() > _jump;
      final due =
          song != null && state.isPlaying && elapsed >= _positionInterval;
      if (signature == _lastSignature && !jumped && !due) return;
      _lastSignature = signature;
      _lastPush = now;
      _lastPosition = state.position;
      _wasPlaying = state.isPlaying;
      // Encadenado: dos envíos a la vez podrían mezclar canciones.
      _pending = _pending.then((_) => _push({...payload, ...colors}));
    } catch (e) {
      debugPrint('Widget no actualizado: $e');
    }
  }

  /// Vuelve a revisar el último estado (cambió un favorito).
  void refresh() {
    final state = _lastState;
    if (state != null) sync(state, _lastUpcoming);
  }

  /// Como [refresh], pero esperando a que el tema termine de cambiar (al
  /// arrastrar el selector de color llegan muchos avisos seguidos).
  void scheduleRefresh() {
    _themeTimer?.cancel();
    _themeTimer = Timer(const Duration(milliseconds: 500), refresh);
  }

  /// Colores del tema elegido, para que el widget combine con la app.
  @visibleForTesting
  static Map<String, String> themeColors() {
    String argb(Color c) => '${c.toARGB32()}';
    final dark = ThemeData.estimateBrightnessForColor(AppTheme.primary) ==
        Brightness.dark;
    return {
      '${kColorPrefix}surface': argb(AppTheme.cardDark),
      '${kColorPrefix}text': argb(AppTheme.textPrimary),
      '${kColorPrefix}sub': argb(AppTheme.textSecondary),
      '${kColorPrefix}accent': argb(AppTheme.primary),
      '${kColorPrefix}onAccent': argb(dark ? Colors.white : Colors.black),
      '${kColorPrefix}highlight':
          argb(AppTheme.isLight ? AppTheme.primary : AppTheme.primaryLight),
    };
  }

  /// Cadena de datos que lee el widget. Sin canción no lleva `kId` (el nativo
  /// muestra el estado vacío).
  @visibleForTesting
  static Map<String, String> buildPayload(
    AudioPlayerState state,
    List<Song> upcoming, {
    bool favorite = false,
    DateTime? now,
  }) {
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
      kShuffle: state.shuffle ? '1' : '0',
      kFavorite: favorite ? '1' : '0',
      kPositionAt: '${(now ?? DateTime.now()).millisecondsSinceEpoch}',
    };
  }

  Future<void> _push(Map<String, String> values) async {
    try {
      // Sin canción se borra el id: el widget nativo pasa al estado vacío.
      await HomeWidget.saveWidgetData<String>(kId, values[kId]);
      for (final entry in values.entries) {
        if (entry.key == kId) continue;
        await HomeWidget.saveWidgetData<String>(entry.key, entry.value);
      }
      await _redraw();
    } catch (e) {
      debugPrint('Widget no actualizado: $e');
    }
  }

  Future<void> _redraw() async {
    await HomeWidget.updateWidget(qualifiedAndroidName: providerName);
    await HomeWidget.updateWidget(qualifiedAndroidName: wavesProviderName);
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
    _themeTimer?.cancel();
    isFavorite = null;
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
      if (item == null || source == null) return;
      final key = '${item.id}|$source';
      if (key == _lastArtSource) return;
      final src = File(source);
      if (!await src.exists()) return;

      // Copia propia con nombre estable: la carátula de la notificación se
      // poda (se conservan 15) y el widget no debe quedarse sin imagen.
      final dir = await getTemporaryDirectory();
      final dst = File(p.join(dir.path, 'widget_art_${p.basename(source)}'));
      if (p.basename(dst.path) != p.basename(src.path)) {
        await src.copy(dst.path);
      }
      _lastArtSource = key;
      await HomeWidget.saveWidgetData<String>(kArt, dst.path);
      // Para no mostrar la carátula de otra canción.
      await HomeWidget.saveWidgetData<String>(kArtId, item.id);
      await _redraw();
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
