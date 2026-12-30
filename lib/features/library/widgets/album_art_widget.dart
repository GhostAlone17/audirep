import 'dart:io';
import 'dart:typed_data';

import 'package:audi_rep/data/local/album_art_service.dart';
import 'package:audi_rep/features/library/custom_covers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Carátula de una canción; si el archivo no tiene, un degradado con icono.
///
/// Si el usuario eligió una carátula propia para esa canción, esa tiene
/// prioridad sobre la incrustada en el archivo.
class AlbumArtWidget extends ConsumerStatefulWidget {
  final int audioId;
  final int? albumId;

  /// Lado en píxeles lógicos; `double.infinity` para llenar el espacio.
  final double size;

  /// Radio de las esquinas; por defecto, proporcional al tamaño.
  final double? radius;

  /// Tope de resolución pedida (fondos borrosos no necesitan más).
  final int? maxPixels;

  /// Si se indica, la imagen se decodifica a ese ancho (para fondos
  /// difuminados, que no necesitan detalle).
  final int? decodeWidth;

  const AlbumArtWidget({
    super.key,
    required this.audioId,
    this.albumId,
    this.size = 50,
    this.radius,
    this.maxPixels,
    this.decodeWidth,
  });

  @override
  ConsumerState<AlbumArtWidget> createState() => _AlbumArtWidgetState();
}

class _AlbumArtWidgetState extends ConsumerState<AlbumArtWidget>
    with WidgetsBindingObserver {
  Future<Uint8List?>? _artwork;
  int? _pixels;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al volver a la app se piden otra vez las carátulas que fallaron (por
  /// ejemplo, si la app arrancó desde un widget, sin pantalla).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final pixels = _pixels;
    if (state != AppLifecycleState.resumed || pixels == null) return;
    if (AlbumArtService.instance.peek(widget.audioId, pixels) != null) return;
    setState(() {
      _artwork = AlbumArtService.instance.artwork(widget.audioId, pixels);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(AlbumArtWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioId != widget.audioId ||
        oldWidget.size != widget.size ||
        oldWidget.maxPixels != widget.maxPixels) {
      _pixels = null;
      _load();
    }
  }

  /// Pide miniaturas pequeñas para listas y grandes solo para el reproductor.
  void _load() {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    // "Llenar el espacio": se pide según la pantalla (antes, un máximo de 800 px
    // que se estiraba y se veía pixelado en pantallas grandes).
    final wanted = widget.size.isFinite
        ? widget.size * ratio
        : MediaQuery.sizeOf(context).longestSide * ratio * 0.6;
    var pixels = wanted <= 200
        ? 200
        : wanted <= 400
            ? 400
            : wanted <= 800
                ? 800
                : 1200;
    final cap = widget.maxPixels;
    if (cap != null && pixels > cap) pixels = cap;
    if (pixels == _pixels) return;
    _pixels = pixels;
    _artwork = AlbumArtService.instance.artwork(widget.audioId, pixels);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final radius = BorderRadius.circular(
      widget.radius ?? (size.isFinite ? size * 0.22 : 16),
    );
    final custom = ref.watch(customCoversProvider)[widget.audioId.toString()];

    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: radius,
        child: custom != null ? _customCover(custom) : _embeddedCover(),
      ),
    );
  }

  /// Carátula elegida por el usuario (archivo privado de la app).
  Widget _customCover(String path) {
    return Image.file(
      File(path),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      cacheWidth: widget.decodeWidth ?? _pixels,
      filterQuality: widget.decodeWidth != null
          ? FilterQuality.medium
          : FilterQuality.high,
      gaplessPlayback: true,
      // Si el archivo se perdió, se vuelve a la carátula normal.
      errorBuilder: (_, __, ___) => _embeddedCover(),
    );
  }

  Widget _embeddedCover() {
    return FutureBuilder<Uint8List?>(
      // Al reciclar filas no debe verse la carátula de la canción anterior.
      key: ValueKey(widget.audioId),
      future: _artwork,
      // Si ya se cargó antes (p. ej. al entrar o salir de pantalla completa),
      // se pinta desde el primer fotograma, sin pasar por el degradado.
      initialData: AlbumArtService.instance.peek(widget.audioId, _pixels!),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return _placeholder();
        return Image.memory(
          bytes,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          cacheWidth: widget.decodeWidth,
          filterQuality: widget.decodeWidth != null
              ? FilterQuality.medium
              : FilterQuality.high,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _placeholder(),
        );
      },
    );
  }

  Widget _placeholder() {
    final hue = ((widget.audioId * 37) % 360).toDouble();
    return LayoutBuilder(
      builder: (context, constraints) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              HSVColor.fromAHSV(1.0, hue, 0.7, 0.8).toColor(),
              HSVColor.fromAHSV(1.0, (hue + 40) % 360, 0.6, 0.6).toColor(),
            ],
          ),
        ),
        child: Center(
          child: Icon(
            Icons.music_note_rounded,
            color: Colors.white.withValues(alpha: 0.9),
            size: constraints.biggest.shortestSide * 0.45,
          ),
        ),
      ),
    );
  }
}
