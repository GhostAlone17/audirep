import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Límites del tono, en segundos.
const int ringtoneMinSeconds = 5;
const int ringtoneMaxSeconds = 40;
const int ringtoneDefaultSeconds = 25;

/// Tramo válido (en segundos) dentro de una canción de [total] segundos.
({int start, int length}) fitRingtoneRange(int start, int length, int total) {
  final longest = math.min(ringtoneMaxSeconds, total);
  final shortest = math.min(ringtoneMinSeconds, total);
  final fitted = length.clamp(shortest, longest);
  return (start: start.clamp(0, total - fitted), length: fitted);
}

/// Extensión del archivo en mayúsculas ("MP3", "M4A"); vacía si no tiene.
String fileExtension(String path) {
  final name = path.split(RegExp(r'[/\\]')).last;
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot + 1).toUpperCase();
}

enum RingtoneResult { ok, needsPermission, error }

/// Recorte y tono de llamada, resueltos en Android (`RingtoneActions.kt`).
class RingtoneService {
  static const MethodChannel _channel = MethodChannel('audi_rep/ringtone');

  Map<String, Object> _range(String path, int startMs, int endMs) =>
      {'path': path, 'startMs': startMs, 'endMs': endMs};

  /// Reproduce solo el tramo; [onDone] avisa cuando termina.
  Future<bool> preview({
    required String path,
    required int startMs,
    required int endMs,
    required void Function() onDone,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'previewDone') onDone();
    });
    try {
      final ok = await _channel.invokeMethod<bool>(
          'preview', _range(path, startMs, endMs));
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> stopPreview() async {
    try {
      await _channel.invokeMethod<void>('stopPreview');
    } on PlatformException {
      // Nada que detener.
    } on MissingPluginException {
      // Sin plugin (pruebas).
    }
  }

  Future<RingtoneResult> setRingtone({
    required String path,
    required int startMs,
    required int endMs,
    required String title,
  }) async {
    try {
      final answer = await _channel.invokeMethod<String>('setRingtone', {
        ..._range(path, startMs, endMs),
        'title': title,
      });
      return switch (answer) {
        'ok' => RingtoneResult.ok,
        'needs_permission' => RingtoneResult.needsPermission,
        _ => RingtoneResult.error,
      };
    } on PlatformException {
      return RingtoneResult.error;
    } on MissingPluginException {
      return RingtoneResult.error;
    }
  }
}

final ringtoneServiceProvider =
    Provider<RingtoneService>((ref) => RingtoneService());
