import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sube cada vez que cambian las canciones de una playlist desde fuera de sus
/// pantallas, para que las que estén abiertas vuelvan a leer la base.
final playlistsRevisionProvider = StateProvider<int>((ref) => 0);
