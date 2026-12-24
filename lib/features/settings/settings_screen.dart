import 'dart:async';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/settings/library_filters_section.dart';
import 'package:audi_rep/features/settings/playback_settings_section.dart';
import 'package:audi_rep/features/visualizer/beat_chart.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:audi_rep/features/visualizer/wave_style_picker.dart';
import 'package:audi_rep/features/settings/sleep_timer_service.dart';
import 'package:audi_rep/features/settings/custom_color_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Pantalla de ajustes: secciones por contexto (Variante A). Cada opción es
/// la misma de siempre; solo cambia cómo se agrupa.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            // Header
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: AppTheme.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  'Ajustes',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── Apariencia ──
            _SectionTitle('Apariencia'),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: Column(
                children: [
                  _ThemeModePicker(),
                  Divider(height: 1, indent: 16, endIndent: 16),
                  _PaletteStrip(),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Reproducción ──
            // Los interruptores van juntos; el temporizador vive en su propia
            // sección (abre una hoja, no conmuta un valor).
            _SectionTitle('Reproducción'),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: PlaybackSettingsSection(),
            ),
            const SizedBox(height: 24),

            // ── Biblioteca ──
            _SectionTitle('Biblioteca'),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: LibraryFiltersSection(),
            ),
            const SizedBox(height: 24),

            // ── Visualizador ──
            // Estilo de ondas y pantalla completa, cada uno en su tarjeta.
            _SectionTitle('Visualizador'),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CardHeader(
                      title: 'Estilo de ondas',
                      subtitle: 'Cómo se dibujan las ondas al reproducir',
                    ),
                    SizedBox(height: 14),
                    WaveStyleRow(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CardHeader(
                      title: 'Pantalla completa',
                      subtitle: 'Se aplica al entrar en pantalla completa',
                    ),
                    SizedBox(height: 12),
                    _OrientationSegment(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // A/B: comparar la detección en vivo con el análisis de ritmo.
            const _SettingsCard(
              child: _LiveOnlyTile(),
            ),
            const SizedBox(height: 24),

            // ── Temporizador de sueño ──
            _SectionTitle('Temporizador de sueño'),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: Column(
                children: [
                  _SleepTimerStatusTile(),
                  Divider(height: 1, indent: 16, endIndent: 16),
                  _SleepTimerDurationTile(),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Acerca de ──
            _SectionTitle('Acerca de'),
            const SizedBox(height: 12),
            _SettingsCard(
              child: Column(
                children: [
                  const _AppVersionTile(),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.code_rounded,
                    iconColor: AppTheme.primary,
                    title: 'Desarrollador',
                    subtitle: 'GhostAlone17',
                  ),
                  const Divider(height: 1, indent: 56),
                  _SettingsTile(
                    icon: Icons.privacy_tip_rounded,
                    iconColor: AppTheme.accent,
                    title: 'Política de privacidad',
                    subtitle: 'Tus datos no salen del dispositivo',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary,
                    ),
                    onTap: () => _showPrivacyPolicy(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Política de Privacidad',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 20),
        ),
        content: SingleChildScrollView(
          child: Text(
            'AudiRep no recopila, almacena ni comparte ningún dato personal.\n\n'
            '• La biblioteca se guarda localmente en tu dispositivo.\n'
            '• No hay conexión a internet requerida.\n'
            '• No hay publicidad ni rastreo.\n\n'
            'Tus canciones nunca salen de tu teléfono.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Entendido',
                style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────── Sub-widgets ──────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: AppTheme.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        textBaseline: TextBaseline.alphabetic,
      ),
    );
  }
}

/// Cabecera de tarjeta: título con su subtítulo, alineados al mismo eje que
/// el resto del contenido (padding 16).
class _CardHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _CardHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;
  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

// ────────────────────────── Control segmentado ──────────────────────────

/// Opción de un [_WideSegment].
class _SegmentOption<T> {
  final String label;
  final IconData? icon;
  final T value;

  const _SegmentOption(this.label, this.icon, this.value);
}

/// Segmentado de ancho completo con tercios iguales: tres botones en un mismo
/// grupo con borde exterior, el elegido resaltado en el color de la paleta.
class _WideSegment<T> extends StatelessWidget {
  final List<_SegmentOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  const _WideSegment({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDarkHover.withValues(alpha: 0.5),
        border: Border.all(color: AppTheme.cardDarkHover, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: option.value == value,
                child: InkWell(
                  onTap: () => onChanged(option.value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    color: option.value == value
                        ? AppTheme.primary
                        : Colors.transparent,
                    child: Center(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.center,
                        children: [
                          if (option.icon != null)
                            Icon(
                              option.icon,
                              size: 16,
                              color: option.value == value
                                  ? Colors.white
                                  : AppTheme.textSecondary,
                            ),
                          Text(
                            option.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: option.value == value
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ────────────────────────── Apariencia ──────────────────────────

/// Opciones del modo claro/oscuro.
class _ThemeOption {
  const _ThemeOption(this.label, this.icon, this.mode);

  final String label;
  final IconData icon;
  final ThemeMode mode;

  static const List<_ThemeOption> list = [
    _ThemeOption('Claro', Icons.light_mode_rounded, ThemeMode.light),
    _ThemeOption('Oscuro', Icons.dark_mode_rounded, ThemeMode.dark),
    _ThemeOption('Sistema', Icons.brightness_auto_rounded, ThemeMode.system),
  ];
}

/// Selector de modo: segmentado de ancho completo (claro, oscuro o el que
/// diga el sistema).
class _ThemeModePicker extends ConsumerWidget {
  const _ThemeModePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Modo',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _WideSegment<ThemeMode>(
            value: mode,
            options: [
              for (final option in _ThemeOption.list)
                _SegmentOption(option.label, option.icon, option.mode),
            ],
            onChanged: (mode) =>
                ref.read(themeModeProvider.notifier).select(mode),
          ),
        ],
      ),
    );
  }
}

/// Selector de tema: una tira horizontal de círculos que se desliza (12
/// paletas), con el nombre de la elegida en la fila del título.
class _PaletteStrip extends ConsumerWidget {
  const _PaletteStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(paletteProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Color',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                current.name,
                style: TextStyle(
                  color: AppTheme.primaryLight,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _CustomSwatch(current: current),
                  const SizedBox(width: 12),
                  for (final palette in AppPalette.all) ...[
                    Semantics(
                      button: true,
                      selected: palette.id == current.id,
                      label: 'Color ${palette.name}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => ref
                            .read(paletteProvider.notifier)
                            .select(palette),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [palette.primary, palette.accent],
                            ),
                            border: Border.all(
                              color: palette.id == current.id
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: palette.id == current.id
                              ? const Icon(Icons.check_rounded,
                                  size: 18, color: Colors.white)
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${AppPalette.all.length} paletas · desliza para ver todas',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          const CustomColorSection(),
        ],
      ),
    );
  }
}

/// Primer círculo de la tira: el color personalizado. Muestra el último que
/// se eligió y, al tocarlo, lo aplica.
class _CustomSwatch extends ConsumerWidget {
  const _CustomSwatch({required this.current});

  final AppPalette current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(paletteProvider.notifier);
    final selected = current.isCustom;
    final color = Color(
      0xFF000000 | (selected ? current.customRgb : notifier.lastCustom),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: 'Color personalizado',
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () =>
            notifier.select(AppPalette.custom(notifier.lastCustom)),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: selected ? Colors.white : Colors.transparent,
              width: 3,
            ),
          ),
          child: Icon(
            selected ? Icons.check_rounded : Icons.tune_rounded,
            size: 18,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

// ────────────────────────── Visualizador ──────────────────────────

/// Interruptor A/B: apaga el análisis de ritmo y deja que la captura en
/// tiempo real detecte los golpes (como la mayoría de visuales). Sirve para
/// comparar en el móvil si el análisis aporta algo visible.
class _LiveOnlyTile extends ConsumerStatefulWidget {
  const _LiveOnlyTile();

  @override
  ConsumerState<_LiveOnlyTile> createState() => _LiveOnlyTileState();
}

class _LiveOnlyTileState extends ConsumerState<_LiveOnlyTile> {
  bool _live = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref
        .read(appPreferencesProvider)
        .getBool(BeatSync.liveOnlyPrefKey)
        .then((v) {
      if (mounted) setState(() => _live = v ?? false);
    }));
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsTile(
      icon: Icons.bolt_rounded,
      iconColor: AppTheme.primary,
      title: 'Detección en vivo',
      subtitle: 'Sin analizar la canción: los golpes se detectan al momento. '
          'Actívalo para comparar con el análisis (más preciso).',
      trailing: Switch(
        value: _live,
        activeThumbColor: AppTheme.primary,
        onChanged: _setLive,
      ),
    );
  }

  Future<void> _setLive(bool value) async {
    setState(() => _live = value);
    final prefs = ref.read(appPreferencesProvider);
    await prefs.setBool(BeatSync.liveOnlyPrefKey, value);
    // Surte efecto en la canción actual: se limpia y se vuelve a preguntar
    // (con el ajuste nuevo), sin reiniciar la app.
    BeatSync.clear();
    final song = ref.read(audioPlayerServiceProvider).currentSong;
    if (song != null) unawaited(BeatSync.follow(song.id, song.data));
  }
}

/// Segmentado de la orientación de pantalla completa (Automático, Vertical,
/// Horizontal). Se aplica en vivo si el reproductor está en pantalla completa.
class _OrientationSegment extends ConsumerWidget {
  const _OrientationSegment();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(orientationLockProvider);

    return _WideSegment<OrientationLock>(
      value: lock,
      options: [
        for (final option in OrientationLock.values)
          _SegmentOption(option.label, null, option),
      ],
      onChanged: (option) =>
          ref.read(orientationLockProvider.notifier).select(option),
    );
  }
}

// ────────────────────────── Temporizador de sueño ──────────────────────────

/// Estado del temporizador con los minutos a la vista.
class _SleepTimerStatusTile extends ConsumerWidget {
  const _SleepTimerStatusTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sleepTimer = ref.watch(sleepTimerProvider);
    final active = sleepTimer.isActive;
    // Se redondea hacia arriba, igual que en la hoja: recién puesto quedan
    // 4:59 de 5 y debe leer "5 min".
    final minutes = (sleepTimer.remaining.inSeconds / 60).ceil();

    return _SettingsTile(
      icon: Icons.timer_rounded,
      iconColor: AppTheme.accent,
      title: active ? 'Temporizador activo' : 'Temporizador de sueño',
      subtitle: active
          ? 'La música se detendrá en $minutes min'
          : 'Apagado',
      trailing: active
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.18),
                border: Border.all(color: AppTheme.primary),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$minutes min',
                style: TextStyle(
                  color: AppTheme.primaryLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}

/// Abre la hoja con las duraciones (5 a 90 min).
class _SleepTimerDurationTile extends ConsumerWidget {
  const _SleepTimerDurationTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Se observa para que el subtítulo refleje el cambio al volver de la hoja.
    ref.watch(sleepTimerProvider);

    return _SettingsTile(
      icon: Icons.schedule_rounded,
      iconColor: AppTheme.textSecondary,
      title: 'Cambiar duración',
      subtitle: '5, 10, 15, 20, 30, 45, 60 o 90 min',
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.textSecondary,
      ),
      onTap: () => showSleepTimerSheet(context),
    );
  }
}

// ────────────────────────── Resto ──────────────────────────

/// Versión leída del propio paquete (pubspec.yaml / versionCode de Android),
/// así no hay que mantener el número a mano en dos sitios.
class _AppVersionTile extends StatefulWidget {
  const _AppVersionTile();

  @override
  State<_AppVersionTile> createState() => _AppVersionTileState();
}

class _AppVersionTileState extends State<_AppVersionTile> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _version = info.buildNumber.isEmpty
            ? info.version
            : '${info.version}+${info.buildNumber}';
      });
    } catch (_) {
      // Plugin no disponible (p. ej. en pruebas): se queda sin versión.
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsTile(
      icon: Icons.music_note_rounded,
      iconColor: AppTheme.primary,
      title: 'AudiRep',
      subtitle: _version.isEmpty ? 'Cargando versión…' : 'Versión $_version',
    );
  }
}

class _SleepTimerSheet extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends ConsumerState<_SleepTimerSheet> {
  final List<int> _durations = [5, 10, 15, 20, 30, 45, 60, 90];

  @override
  Widget build(BuildContext context) {
    final currentSleepTimer = ref.watch(sleepTimerProvider);

    // Misma estructura que la hoja de detalle de canción (que sí se ve
    // completa): SafeArea + tope de alto + contenido desplazable. Sin el tope,
    // la hoja se cortaba a media pantalla y no se alcanzaban las opciones.
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Temporizador de sueño',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'La música se detendrá automáticamente',
                  style:
                      TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _durations.map((min) {
                    // Se redondea hacia arriba: recién puesto quedan 4:59 de 5.
                    final isSelected = currentSleepTimer.isActive &&
                        (currentSleepTimer.remaining.inSeconds / 60).ceil() ==
                            min;
                    return GestureDetector(
                      onTap: () {
                        ref.read(sleepTimerProvider.notifier).startMinutes(min);
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 70,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.cardDarkHover,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.cardDarkHover,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '${min}m',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (currentSleepTimer.isActive) ...[
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () {
                      ref.read(sleepTimerProvider.notifier).stop();
                      Navigator.pop(context);
                    },
                    child: const Text(
                      'Detener temporizador',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hoja del temporizador de sueño (también se abre desde el reproductor).
void showSleepTimerSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Fondo transparente: el redondeado y el color van en el contenido, igual
    // que en la hoja de detalle de canción, para que respete el alto máximo.
    backgroundColor: Colors.transparent,
    builder: (context) => _SleepTimerSheet(),
  );
}
