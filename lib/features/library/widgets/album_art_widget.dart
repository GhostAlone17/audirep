import 'package:flutter/material.dart';

class AlbumArtWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    // Precomputed gradient colors based on ID (cached by Flutter const system)
    final hue = ((audioId * 37) % 360).toDouble();
    final color1 = HSVColor.fromAHSV(1.0, hue, 0.7, 0.8).toColor();
    final color2 =
        HSVColor.fromAHSV(1.0, (hue + 40) % 360, 0.6, 0.6).toColor();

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
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white.withValues(alpha: 0.9),
        size: size * 0.45,
      ),
    );
  }
}
