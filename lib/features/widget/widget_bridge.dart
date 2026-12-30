import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Brightness, Color, Colors, ThemeData;
import 'package:home_widget/home_widget.dart';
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
  static const String queueProviderName =
      'com.example.audi_rep.widget.AudiRepQueueWidgetProvider';
  static const String cardsProviderName =
      'com.example.audi_rep.widget.AudiRepCardsWidgetProvider';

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
  static const kColorPrefix = 'widget.color.';
  static const kList = 'widget.list';
  static const kListPosition = 'widget.list.position';
  static const kListHeader = 'widget.list.header';


  /// Cuántas canciones de "A continuación" se envían al widget W1.
  static const int upcomingCount = 3;


  /// Dice si una canción es favorita. La pone el reproductor.
  bool Function(String songId)? isFavorite;

  AudioPlayerState? _lastState;
  List<Song> _lastUpcoming = const [];
  String? _lastSignature;
  Timer? _debounce;
  Timer? _artRetry;
  List<Song>? _hashedQueue;
  int _queueSig = 0;
  Future<void> _pending = Future.value();
  Timer? _themeTimer;
  /// Ruta de la imagen de una canción (null si no tiene). La pone el
  /// reproductor.
  Future<String?> Function(Song song)? artPath;

  /// Actualiza los datos del widget con el estado actual del reproductor.
  /// [upcoming] son las próximas canciones en orden de reproducción.
  void sync(
    AudioPlayerState state,
    List<Song> upcoming, {
    List<Song>? queue,
    int? position,
  }) {
    _queue = queue ?? _queue;
    _queuePosition = position ?? _queuePosition;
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
      // Sin canción (arrancando o cargando) se conserva lo último que se veía.
      if (payload.isEmpty) return;
      final colors = themeColors();
      // Esto corre cada 250 ms: la cola solo se recorre si es otra lista.
      if (!identical(_queue, _hashedQueue)) {
        _hashedQueue = _queue;
        _queueSig = Object.hashAll([for (final s in _queue) s.id]);
      }
      // Solo lo que el widget muestra: ni el tiempo ni la duración.
      final signature = jsonEncode([
        for (final key in const [kId, kTitle, kArtist, kPlaying, kFavorite])
          payload[key],
        ...colors.values,
        _queueSig,
        _queue.length,
        _queuePosition,
      ]);
      if (signature == _lastSignature) return;
      _lastSignature = signature;
      final list = _list(_queueSig);
      // Encadenado: dos envíos a la vez podrían mezclar canciones.
      // Solo la actual: la cola no muestra carátulas.
      final songs = [if (payload.isNotEmpty) song!];
      final values = {...payload, ...colors, ...list};
      // Un cambio de canción avisa varias veces seguidas: se espera un
      // momento y se envía solo lo último.
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 120), () {
        // La cola es un JSON grande: solo se reescribe si cambió.
        final listJson = values[kList]!;
        if (listJson == _sentList) values.remove(kList);
        _pending = _pending.then((_) async {
          if (await _push(values, songs)) {
            _sentList = listJson;
          } else {
            _lastSignature = null; // se reintenta con el siguiente aviso
          }
        });
      });
    } catch (e) {
      debugPrint('Widget no actualizado: $e');
    }
  }

  String _artSong = '';
  String _artPathSent = '';
  int _artTries = 0;
  List<Song> _queue = const [];
  int _queuePosition = 0;
  /// JSON de la cola construido: se reutiliza mientras no cambie.
  String? _builtList;
  int? _builtListSig;
  /// JSON de la cola ya escrito en preferencias (se confirma tras el envío).
  String? _sentList;

  /// Cola **completa** para los widgets, sin límite: de donde venga la
  /// reproducción (carpeta, playlist, sección…). La posición va siempre; el
  /// JSON solo se reconstruye si cambian las canciones o su orden ([sig]).
  Map<String, String> _list(int sig) {
    final total = _queue.length;
    if (_builtList == null || sig != _builtListSig) {
      _builtListSig = sig;
      String time(int ms) =>
          '${ms ~/ 60000}:${(ms ~/ 1000 % 60).toString().padLeft(2, '0')}';
      _builtList = jsonEncode([
        for (var i = 0; i < total; i++)
          {
            'i': i,
            'n': '${i + 1}',
            't': _queue[i].title,
            'a': _queue[i].artist,
            'd': time(_queue[i].durationMs),
          },
      ]);
    }
    return {
      kList: _builtList!,
      kListPosition: '$_queuePosition',
      kListHeader: 'Cola actual (${_queuePosition + 1}/$total)',
    };
  }

  /// Vuelve a revisar el último estado (cambió un favorito).
  void refresh() {
    final state = _lastState;
    if (state != null) sync(state, _lastUpcoming);
  }

  /// Redibuja aunque los textos no hayan cambiado (cambió una carátula).
  void reloadArt() {
    _lastSignature = null;
    refresh();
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
    if (song == null) return const {};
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

  /// Añade las carátulas: se piden aquí, por canción, para que nunca quede la
  /// de otra ni dependa de la notificación.
  Future<bool> _push(Map<String, String> values, List<Song> songs) async {
    try {
      if (values.containsKey(kId) && songs.isNotEmpty) {
        final paths = [for (final s in songs) await _art(s)];
        values[kArt] = paths.first;
        final id = songs.first.id;
        if (id != _artSong) {
          _artSong = id;
          _artPathSent = '';
          _artTries = 0;
        }
        if (paths.first.isNotEmpty) {
          _artPathSent = paths.first;
        } else {
          values[kArt] = _artPathSent;
          // Se reintenta más tarde, con límite: hay canciones sin imagen.
          if (_artTries++ < 3) {
            _artRetry?.cancel();
            _artRetry = Timer(const Duration(seconds: 2), reloadArt);
          }
        }
        values[kQueue] = jsonEncode([
          for (var i = 1; i < songs.length; i++)
            {'t': songs[i].title, 'a': songs[i].artist, 'p': paths[i]},
        ]);
      }
      // Sin canción se borra el id: el widget nativo pasa al estado vacío.
      final list = values.remove(kList);
      if (list != null) {
        final dir = await getApplicationSupportDirectory();
        final tmp = File('${dir.path}/widget_queue.tmp');
        await tmp.writeAsString(list, flush: true);
        final file = await tmp.rename('${dir.path}/widget_queue.json');
        await HomeWidget.saveWidgetData<String>(kList, null);
        await HomeWidget.saveWidgetData<String>('widget.list.file', file.path);
      }
      await HomeWidget.saveWidgetData<String>(kId, values[kId]);
      for (final entry in values.entries) {
        if (entry.key == kId) continue;
        await HomeWidget.saveWidgetData<String>(entry.key, entry.value);
      }
      for (final name in [providerName, queueProviderName, cardsProviderName]) {
        await HomeWidget.updateWidget(qualifiedAndroidName: name);
      }
      return true;
    } catch (e) {
      debugPrint('Widget no actualizado: $e');
      return false;
    }
  }

  /// Cadena vacía = sin imagen (el widget dibuja la nota).
  Future<String> _art(Song song) async {
    try {
      return await artPath?.call(song) ?? '';
    } catch (e) {
      debugPrint('Carátula del widget: $e');
      return '';
    }
  }

  void detach() {
    _themeTimer?.cancel();
    _debounce?.cancel();
    _artRetry?.cancel();
    isFavorite = null;
    artPath = null;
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
