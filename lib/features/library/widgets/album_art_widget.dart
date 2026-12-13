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
    // Gradiente basado en el ID para variedad visual
    final hue = ((audioId * 37) % 360).toDouble();
    final color1 = HSVColor.fromAHSV(1.0, hue, 0.7, 0.8).toColor();
    final color2 = HSVColor.fromAHSV(1.0, (hue + 40) % 360, 0.6, 0.6).toColor();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color1, color2],
        ),
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          BoxShadow(
            color: color1.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white.withOpacity(0.9),
        size: size * 0.45,
      ),
    );
  }
}
