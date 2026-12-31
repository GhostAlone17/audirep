import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsService {
  final AudioNativeBridge _native = AudioNativeBridge();

  /// Android 13+ (API 33) usa READ_MEDIA_AUDIO; anteriores, almacenamiento.
  /// Se decide por la versión real del sistema: en Android <= 12,
  /// `Permission.audio` no corresponde a ningún permiso del manifiesto.
  Future<Permission> _audioPermission() async {
    final sdk = await _native.getSdkInt();
    return sdk >= 33 ? Permission.audio : Permission.storage;
  }

  /// Verifica (sin mostrar diálogos) si ya se concedió el acceso al audio.
  Future<bool> hasAudioPermission() async {
    final permission = await _audioPermission();
    return permission.isGranted;
  }

  /// Solicita acceso al audio. Devuelve true si quedó concedido.
  ///
  /// Si está denegado de forma permanente, ofrece abrir Ajustes y devuelve
  /// false: al volver de Ajustes la pantalla debe re-verificar con
  /// [hasAudioPermission] (`openAppSettings` no espera al usuario).
  /// [beforeDialog] avisa antes de mostrar un diálogo propio, para quitar lo
  /// que lo taparía (la pantalla de carga).
  Future<bool> requestAudioStoragePermission(
    BuildContext context, {
    VoidCallback? beforeDialog,
  }) async {
    final permission = await _audioPermission();

    var status = await permission.status;
    if (status.isGranted) return true;

    status = await permission.request();
    if (status.isGranted) return true;

    if (status.isPermanentlyDenied && context.mounted) {
      beforeDialog?.call();
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Permiso requerido'),
          content: const Text(
            'Para reproducir música necesitamos acceso a tus archivos de '
            'audio. Por favor, habilítalo en Ajustes.',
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
      if (openSettings == true) await openAppSettings();
    }
    return false;
  }

  /// Notificaciones (Android 13+): sin este permiso puede no verse la
  /// notificación de reproducción. La música suena igual si se rechaza.
  Future<void> requestNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) await Permission.notification.request();
    } catch (_) {
      // Plugin no disponible (pruebas): no es crítico.
    }
  }

  /// Micrófono: Android lo exige para el `Visualizer` (captura FFT).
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
