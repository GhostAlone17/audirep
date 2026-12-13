import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AlbumArtWidget extends ConsumerWidget {
  final int audioId;
  final int? albumId;
  final double size;

  const AlbumArtWidget({
    super.key,
    required this.audioId,
    this.albumId,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Placeholder con gradiente basado en el ID
    final color = Colors.primaries[audioId % Colors.primaries.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withOpacity(0.6)],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.music_note,
        color: Colors.white.withOpacity(0.8),
        size: size * 0.5,
      ),
    );
  }
}
