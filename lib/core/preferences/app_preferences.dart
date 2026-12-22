import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Preferencias pequeñas guardadas en un JSON local.
///
/// Si no se puede leer o escribir, la app sigue con los valores por defecto.
class AppPreferences {
  Map<String, dynamic>? _cache;
  Future<void> _pendingWrite = Future.value();

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'preferences.json'));
  }

  Future<Map<String, dynamic>> _load() async {
    if (_cache != null) return _cache!;
    var data = <String, dynamic>{};
    try {
      final file = await _file();
      if (await file.exists()) {
        data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      }
    } catch (_) {}
    return _cache ??= data;
  }

  Future<String?> getString(String key) async {
    final value = (await _load())[key];
    return value is String ? value : null;
  }

  Future<void> setString(String key, String value) => _set(key, value);

  Future<bool?> getBool(String key) async {
    final value = (await _load())[key];
    return value is bool ? value : null;
  }

  Future<void> setBool(String key, bool value) => _set(key, value);

  Future<void> _set(String key, Object value) async {
    final data = await _load();
    data[key] = value;
    // Las escrituras se encadenan para no pisarse entre sí.
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await (await _file()).writeAsString(jsonEncode(data));
      } catch (_) {}
    });
    return _pendingWrite;
  }
}

final appPreferencesProvider = Provider((ref) => AppPreferences());
