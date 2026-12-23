import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Preferencias pequeñas guardadas en un JSON local.
///
/// Si no se puede leer o escribir, la app sigue con los valores por defecto,
/// pero nunca pisa lo guardado sin haberlo leído antes.
class AppPreferences {
  AppPreferences({Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _directory;
  Map<String, dynamic>? _cache;
  Future<void> _pendingWrite = Future.value();

  /// Cambios hechos en esta sesión; mandan sobre lo leído del disco.
  final Map<String, Object> _changes = {};

  static const int _readAttempts = 3;

  Future<File> _file() async {
    final dir = await _directory();
    return File(p.join(dir.path, 'preferences.json'));
  }

  /// null = ahora no se puede leer. No se guarda en caché, así el siguiente
  /// acceso vuelve a intentarlo.
  Future<Map<String, dynamic>?> _load() async {
    for (var attempt = 1; _cache == null; attempt++) {
      try {
        final file = await _file();
        final data = await _read(file) ?? await _read(_backup(file));
        _cache ??= data ?? <String, dynamic>{};
      } catch (_) {
        if (attempt >= _readAttempts) return null;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    return _cache;
  }

  static File _backup(File file) => File('${file.path}.bak');

  /// null si no existe o está dañado. Los errores de disco se propagan.
  static Future<Map<String, dynamic>?> _read(File file) async {
    if (!await file.exists()) return null;
    final text = await file.readAsString();
    try {
      final data = jsonDecode(text);
      return data is Map<String, dynamic> ? data : null;
    } on FormatException {
      return null;
    }
  }

  /// Escribe aparte y renombra: el archivo nunca queda a medias.
  static Future<void> _replace(File file, String text) async {
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }

  Future<Object?> _get(String key) async =>
      _changes[key] ?? (await _load())?[key];

  Future<String?> getString(String key) async {
    final value = await _get(key);
    return value is String ? value : null;
  }

  Future<void> setString(String key, String value) => _set(key, value);

  Future<bool?> getBool(String key) async {
    final value = await _get(key);
    return value is bool ? value : null;
  }

  Future<void> setBool(String key, bool value) => _set(key, value);

  Future<void> _set(String key, Object value) {
    _changes[key] = value;
    // Las escrituras se encadenan para no pisarse entre sí.
    return _pendingWrite = _pendingWrite.then((_) async {
      try {
        final data = await _load();
        if (data == null) return; // sin leer lo anterior no se sobrescribe
        data.addAll(_changes);
        final text = jsonEncode(data);
        final file = await _file();
        await _replace(file, text);
        await _replace(_backup(file), text);
      } catch (_) {}
    });
  }
}

final appPreferencesProvider = Provider((ref) => AppPreferences());
