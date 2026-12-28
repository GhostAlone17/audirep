import 'dart:async';

import 'package:audi_rep/core/files/ringtone.dart';
import 'package:audi_rep/core/files/ringtone_notice.dart';
import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/domain/entities/song.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  RingtoneStage _stage = RingtoneStage.form;

  /// Solo para fallos de la vista previa (el resultado del tono se muestra
  /// en su propia pantalla de aviso).
  String? _message;

  bool get _saving => _stage == RingtoneStage.saving;

  /// Que el aviso de "guardando" no parpadee si todo sale muy rápido.
  static const Duration _minSaving = Duration(milliseconds: 700);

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

  String _time(int s) => clock(s);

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
      _stage = RingtoneStage.saving;
      _playing = false;
      _message = null;
    });
    final started = DateTime.now();
    // Android 9 y anteriores necesitan permiso para guardar el archivo.
    final sdk = await ref.read(audioNativeBridgeProvider).getSdkInt();
    if (sdk > 0 && sdk < 29 && !(await Permission.storage.request()).isGranted) {
      if (mounted) setState(() => _stage = RingtoneStage.storage);
      return;
    }
    final result = await _service.setRingtone(
      path: widget.song.data,
      startMs: _start * 1000,
      endMs: (_start + _length) * 1000,
      title: widget.song.title,
    );
    if (result == RingtoneResult.ok) {
      final left = _minSaving - DateTime.now().difference(started);
      if (left > Duration.zero) await Future<void>.delayed(left);
    }
    if (!mounted) return;
    if (result == RingtoneResult.ok) unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _stage = switch (result) {
        RingtoneResult.ok => RingtoneStage.done,
        RingtoneResult.needsPermission => RingtoneStage.permission,
        RingtoneResult.error => RingtoneStage.failed,
      };
    });
  }

  /// Vuelve al formulario con el mismo tramo.
  void _backToForm() => setState(() => _stage = RingtoneStage.form);

  void _onPrimary() {
    if (_stage == RingtoneStage.done) {
      Navigator.of(context).pop();
    } else {
      _apply(); // Continuar / Intentar de nuevo
    }
  }

  Widget _control({
    required String label,
    required String text,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    final canMove = max > min;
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

    final notice = ringtoneNotice(
      _stage,
      songTitle: widget.song.title,
      start: _start,
      length: _length,
    );

    // Mientras se guarda no se cierra la hoja: se perdería el aviso.
    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: notice != null
              ? _NoticeView(
                  key: ValueKey(_stage),
                  notice: notice,
                  onPrimary: _onPrimary,
                  onSecondary: _backToForm,
                )
              : KeyedSubtree(
                  key: const ValueKey('form'),
                  child: _form(usable, longest, shortest),
                ),
        ),
      ),
    );
  }

  Widget _form(bool usable, int longest, int shortest) {
    return SingleChildScrollView(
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
              onPressed: usable ? _togglePreview : null,
              icon: Icon(
                  _playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
              label: Text(_playing ? 'Detener' : 'Escuchar el recorte'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: usable ? _apply : null,
              child: const Text('Usar como tono'),
            ),
            const SizedBox(height: 8),
            Text(
              _message ?? 'La canción original no se modifica.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
    );
  }
}

/// Pantalla de aviso dentro de la hoja: un círculo grande con el estado,
/// un título corto y qué hacer a continuación.
class _NoticeView extends StatelessWidget {
  const _NoticeView({
    super.key,
    required this.notice,
    required this.onPrimary,
    required this.onSecondary,
  });

  final RingtoneNotice notice;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  /// Color del círculo, del icono sobre él y el icono mismo.
  (Color, Color, IconData?) get _look => switch (notice.tone) {
        NoticeTone.working => (AppTheme.primary, Colors.white, null),
        NoticeTone.success => (
            const Color(0xFF2ECC71),
            const Color(0xFF06240F),
            Icons.check_rounded,
          ),
        NoticeTone.attention => (
            const Color(0xFFFFC857),
            const Color(0xFF2B1E00),
            Icons.priority_high_rounded,
          ),
        NoticeTone.problem => (
            const Color(0xFFFF7B7B),
            const Color(0xFF330000),
            Icons.close_rounded,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final (color, onColor, icon) = _look;
    final still = MediaQuery.disableAnimationsOf(context);

    final badge = icon == null
        ? SizedBox(
            width: 88,
            height: 88,
            child: CircularProgressIndicator(
              strokeWidth: 8,
              color: AppTheme.primaryLight,
              backgroundColor: AppTheme.textPrimary.withValues(alpha: 0.12),
            ),
          )
        : TweenAnimationBuilder<double>(
            // El círculo "salta" un poco al aparecer.
            tween: Tween(begin: still ? 1 : 0.5, end: 1),
            duration: still ? Duration.zero : const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              width: 132,
              height: 132,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Un halo suave alrededor, para que no se vea tan seco.
                color: color.withValues(alpha: 0.18),
              ),
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, size: 60, color: onColor),
              ),
            ),
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Lo lee el lector de pantalla al aparecer.
            Semantics(
              liveRegion: true,
              container: true,
              label: '${notice.title}. ${notice.detail}',
              child: ExcludeSemantics(
                child: Column(
                  children: [
                    badge,
                    const SizedBox(height: 24),
                    Text(
                      notice.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      notice.detail,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    if (notice.caption != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        notice.caption!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (notice.primaryLabel != null) ...[
              const SizedBox(height: 28),
              FilledButton(
                onPressed: onPrimary,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(notice.primaryLabel!),
              ),
            ],
            if (notice.secondaryLabel != null)
              TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: AppTheme.primaryLight,
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(notice.secondaryLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
