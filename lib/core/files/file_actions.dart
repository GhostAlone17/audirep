import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Acciones sobre archivos de la biblioteca, resueltas en Android
/// (`FileActions.kt`): compartir por el menú del sistema, borrar el archivo y
/// elegir una imagen para la carátula.
///
/// Todas devuelven `false`/`null` si el plugin no está disponible (por ejemplo
/// en pruebas sobre escritorio), para que la UI nunca se rompa.
class FileActions {
  static const MethodChannel _channel = MethodChannel('audi_rep/files');

  /// Menú de compartir del sistema para las canciones con esos ids de
  /// MediaStore. Devuelve false si el sistema no pudo abrirlo.
  Future<bool> share(List<int> audioIds) async {
    if (audioIds.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('share', {'ids': audioIds});
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Borra el archivo de la canción. En Android 11+ el sistema pide
  /// confirmación antes; en anteriores borra directo (el permiso de
  /// almacenamiento se pide desde la UI con `Permission.storage`).
  ///
  /// Devuelve false si el usuario canceló o no se pudo borrar.
  Future<bool> delete({required int audioId, required String path}) async {
    try {
      final ok = await _channel.invokeMethod<bool>('delete', {
        'id': audioId,
        'path': path,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Selector de imágenes del sistema; devuelve la ruta de la COPIA guardada
  /// en el almacenamiento privado de AudiRep, o null si se canceló.
  Future<String?> pickImage() async {
    try {
      return await _channel.invokeMethod<String>('pickImage');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

final fileActionsProvider = Provider<FileActions>((ref) => FileActions());
