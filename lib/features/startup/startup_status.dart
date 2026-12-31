import 'package:flutter_riverpod/flutter_riverpod.dart';

/// En qué va el arranque. La pantalla de carga se quita al llegar a [done].
enum StartupPhase {
  /// Cargando la biblioteca guardada.
  loading,

  /// Un widget arrancó la app sin pantalla: se espera a que se abra.
  waitingForActivity,

  /// Android está preguntando por el permiso de música.
  askingPermission,

  /// Dejando lista la última canción.
  restoring,

  done,
}

final startupPhaseProvider =
    StateProvider<StartupPhase>((ref) => StartupPhase.loading);
