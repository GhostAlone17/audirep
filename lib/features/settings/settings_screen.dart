import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/widgets/choice_button.dart';
import 'package:audi_rep/features/settings/playback_settings_section.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:audi_rep/features/visualizer/wave_style_picker.dart';
import 'package:audi_rep/features/settings/sleep_timer_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Pantalla de ajustes con diseño moderno.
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
                  _PalettePicker(),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Reproducción ──
            // Los interruptores van juntos y el temporizador (que abre una
            // hoja, no conmuta) queda separado al final de la misma tarjeta.
            _SectionTitle('Reproducción'),
            const SizedBox(height: 12),
            const _SettingsCard(
              child: Column(
                children: [
                  PlaybackSettingsSection(),
                  Divider(height: 1, indent: 16, endIndent: 16),
                  _SleepTimerTile(),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Reproductor ──
            _SectionTitle('Reproductor'),
            const SizedBox(height: 12),
            const _SettingsCard(child: _WaveSettings()),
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
                color: iconColor.withOpacity(0.15),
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

/// Interruptor que abre la hoja del temporizador de sueño. Va en la tarjeta
/// de Reproducción, separado de los interruptores porque no conmuta un
/// valor: lanza una acción.
class _SleepTimerTile extends ConsumerWidget {
  const _SleepTimerTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sleepTimer = ref.watch(sleepTimerProvider);
    return _SettingsTile(
      icon: Icons.timer_rounded,
      iconColor: AppTheme.accent,
      title: 'Temporizador de sueño',
      subtitle: sleepTimer.isActive
          ? 'Se detendrá en ${sleepTimer.remaining.inMinutes} min'
          : 'Apagado',
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.textSecondary,
      ),
      onTap: () => showSleepTimerSheet(context),
    );
  }
}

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
                    color: AppTheme.textSecondary.withOpacity(0.3),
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

/// Selector de modo: claro, oscuro o el que diga el sistema.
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
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Claro, oscuro o el que diga el sistema',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in _ThemeOption.list)
                ChoiceButton(
                  icon: option.icon,
                  label: option.label,
                  selected: option.mode == mode,
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .select(option.mode),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Selector de tema: un círculo por paleta.
class _PalettePicker extends ConsumerWidget {
  const _PalettePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(paletteProvider);

    return Padding(
      padding: EdgeInsets.all(16),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final palette in AppPalette.all)
            Semantics(
              button: true,
              selected: palette.id == current.id,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () =>
                    ref.read(paletteProvider.notifier).select(palette),
                child: SizedBox(
                  width: 72,
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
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
                                color: Colors.white)
                            : null,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        palette.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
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

/// Estilo de onda y orientación de la pantalla completa.
class _WaveSettings extends ConsumerWidget {
  const _WaveSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(orientationLockProvider);
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Estilo de ondas',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 15),
          ),
          const SizedBox(height: 12),
          const WaveStylePicker(),
          const SizedBox(height: 20),
          Text(
            'Pantalla completa',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 15),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in OrientationLock.values)
                ChoiceButton(
                  icon: option.icon,
                  label: option.label,
                  selected: option == lock,
                  onTap: () => ref
                      .read(orientationLockProvider.notifier)
                      .select(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
