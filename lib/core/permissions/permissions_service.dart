import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsService {
  /// Solicita permiso de audio/almacenamiento.
  /// Devuelve true si el permiso fue concedido.
  Future<bool> requestAudioStoragePermission(BuildContext context) async {
    // Android 13+ usa READ_MEDIA_AUDIO, anteriores usan READ_EXTERNAL_STORAGE
    var status = await Permission.audio.status;

    if (status.isGranted) return true;

    if (status.isDenied) {
      status = await Permission.audio.request();
      if (status.isGranted) return true;
    }

    // Fallback: intentar permiso de almacenamiento para Android < 13
    if (status.isPermanentlyDenied) {
      status = await Permission.storage.status;
      if (status.isGranted) return true;

      if (status.isDenied) {
        status = await Permission.storage.request();
        if (status.isGranted) return true;
      }

      // Si está permanentemente denegado, mostrar diálogo para ir a ajustes
      if (status.isPermanentlyDenied && context.mounted) {
        final result = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Permiso requerido'),
            content: const Text(
              'Para reproducir música necesitamos acceso a tus archivos de audio. '
              'Por favor, habilita el permiso en Ajustes.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Abrir ajustes'),
              ),
            ],
          ),
        );
        if (result == true) {
          await openAppSettings();
          // Re-verificar después de volver
          status = await Permission.audio.status;
          return status.isGranted;
        }
      }
    }

    return status.isGranted;
  }

  /// Verifica si el permiso de audio ya fue concedido.
  Future<bool> hasAudioPermission() async {
    final status = await Permission.audio.status;
    return status.isGranted;
  }

  /// Solicita permiso de micrófono (para futuras funciones).
  Future<bool> requestMicrophonePermission(BuildContext context) async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return true;
    status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> hasMicrophonePermission() async {
    final status = await Permission.microphone.status;
    return status.isGranted;
  }
}

final permissionsServiceProvider = Provider((ref) => PermissionsService());
