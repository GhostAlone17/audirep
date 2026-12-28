import 'dart:async';

import 'package:audi_rep/core/files/ringtone.dart';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// Elige el tramo de una canción que sonará como tono de llamada.
class RingtoneSheet extends ConsumerStatefulWidget {
  const RingtoneSheet({super.key, required this.song});

  final Song song;

  static Future<void> show(BuildContext context, Song song) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      isScrollControlled: true,
      useSafeArea: true,
      // Arrastrar los controles no debe cerrar la hoja.
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RingtoneSheet(song: song),
    );
  }

  @override
  ConsumerState<RingtoneSheet> createState() => _RingtoneSheetState();
}

class _RingtoneSheetState extends ConsumerState<RingtoneSheet> {
  late final RingtoneService _service;
  late final int _total = widget.song.durationMs ~/ 1000;
  int _start = 0;
  int _length = ringtoneDefaultSeconds;
  bool _playing = false;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    // Se lee aquí: en dispose() ya no se puede usar `ref`.
    _service = ref.read(ringtoneServiceProvider);
    _set(0, ringtoneDefaultSeconds);
  }

  @override
  void dispose() {
    unawaited(_service.stopPreview());
    super.dispose();
  }

  void _set(int start, int length) {
    final range = fitRingtoneRange(start, length, _total);
    _start = range.start;
    _length = range.length;
  }

  /// Cambia el tramo y detiene la vista previa, que ya no corresponde.
  void _change(int start, int length) {
    if (_playing) unawaited(_service.stopPreview());
    setState(() {
      _playing = false;
      _message = null;
      _set(start, length);
    });
  }

  String _time(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  Future<void> _togglePreview() async {
    if (_playing) {
      setState(() => _playing = false);
      await _service.stopPreview();
      return;
    }
    await ref.read(audioPlayerServiceProvider.notifier).pause();
    if (!mounted) return;
    setState(() {
      _playing = true;
      _message = null;
    });
    final start = _start;
    final length = _length;
    final ok = await _service.preview(
      path: widget.song.data,
      startMs: start * 1000,
      endMs: (start + length) * 1000,
      onDone: () {
        if (mounted) setState(() => _playing = false);
      },
    );
    // Si mientras tanto se movió el tramo, la respuesta ya no aplica.
    if (!mounted || start != _start || length != _length) return;
    if (!ok && _playing) {
      setState(() {
        _playing = false;
        _message = 'No se pudo reproducir este tramo';
      });
    }
  }

  Future<void> _apply() async {
    unawaited(_service.stopPreview());
    setState(() {
      _busy = true;
      _playing = false;
      _message = null;
    });
    // Android 9 y anteriores necesitan permiso para guardar el archivo.
    final sdk = await ref.read(audioNativeBridgeProvider).getSdkInt();
    if (sdk > 0 && sdk < 29 && !(await Permission.storage.request()).isGranted) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = 'Se necesita permiso de almacenamiento';
        });
      }
      return;
    }
    final result = await _service.setRingtone(
      path: widget.song.data,
      startMs: _start * 1000,
      endMs: (_start + _length) * 1000,
      title: widget.song.title,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = switch (result) {
        RingtoneResult.ok => 'Listo: es tu nuevo tono de llamada',
        RingtoneResult.needsPermission =>
          'Activa "Modificar ajustes del sistema" para AudiRep, regresa y '
              'vuelve a tocar el botón',
        RingtoneResult.error => 'No se pudo poner el tono',
      };
    });
  }

  Widget _control({
    required String label,
    required String text,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    final canMove = !_busy && max > min;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: $text',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        ),
        Row(
          children: [
            IconButton(
              tooltip: '$label: un segundo menos',
              onPressed:
                  canMove && value > min ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_rounded),
              color: AppTheme.textPrimary,
            ),
            Expanded(
              child: Slider(
                value: value.toDouble(),
                min: min.toDouble(),
                max: max > min ? max.toDouble() : min + 1,
                activeColor: AppTheme.primary,
                onChanged: canMove ? (v) => onChanged(v.round()) : null,
              ),
            ),
            IconButton(
              tooltip: '$label: un segundo más',
              onPressed:
                  canMove && value < max ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_rounded),
              color: AppTheme.textPrimary,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final usable = _total > 0;
    final longest = fitRingtoneRange(0, ringtoneMaxSeconds, _total).length;
    final shortest = fitRingtoneRange(0, ringtoneMinSeconds, _total).length;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tono de llamada',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Text(
              '${_time(_start)} – ${_time(_start + _length)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.primaryLight,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            _control(
              label: 'Inicio',
              text: _time(_start),
              value: _start,
              min: 0,
              max: _total - _length,
              onChanged: (v) => _change(v, _length),
            ),
            _control(
              label: 'Duración',
              text: '$_length s',
              value: _length,
              min: shortest,
              max: longest,
              onChanged: (v) => _change(_start, v),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: usable && !_busy ? _togglePreview : null,
              icon: Icon(
                  _playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
              label: Text(_playing ? 'Detener' : 'Escuchar el recorte'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: usable && !_busy ? _apply : null,
              child: Text(_busy ? 'Guardando…' : 'Usar como tono'),
            ),
            const SizedBox(height: 8),
            Text(
              _message ?? 'La canción original no se modifica.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
