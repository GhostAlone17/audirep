import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PermissionsService {
  Future<bool> requestAudioStoragePermission(BuildContext context) async {
    // Simular permiso concedido para desarrollo
    // En producción, usar permission_handler
    return true;
  }

  Future<bool> requestMicrophonePermission(BuildContext context) async {
    return true;
  }

  Future<bool> hasMicrophonePermission() async {
    return true;
  }
}

final permissionsServiceProvider = Provider((ref) => PermissionsService());
