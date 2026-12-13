import 'package:audi_rep/core/providers/theme_provider.dart';
import 'package:audi_rep/features/player/gapless_config.dart';
import 'package:audi_rep/features/settings/playback_settings_section.dart';
import 'package:audi_rep/features/settings/sleep_timer_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pantalla de ajustes (Sprint 6).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final sleepTimer = ref.watch(sleepTimerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Sección: Apariencia
          _SectionHeader(title: 'Apariencia'),
          SwitchListTile(
            title: const Text('Tema oscuro'),
            subtitle: const Text('Modo AMOLED / negro'),
            value: themeMode == ThemeMode.dark,
            onChanged: (value) {
              ref.read(themeModeProvider.notifier).toggle();
            },
          ),
          const Divider(),

          // Sección: Reproducción
          const PlaybackSettingsSection(),
          const Divider(),
          ListTile(
            title: const Text('Sleep Timer'),
            subtitle: Text(
              sleepTimer.isActive
                  ? _formatDuration(sleepTimer.remaining)
                  : 'Desactivado',
            ),
            trailing: const Icon(Icons.timer),
            onTap: () => _showSleepTimerDialog(),
          ),
          const Divider(),

          // Sección: Información
          _SectionHeader(title: 'Información'),
          const ListTile(
            title: Text('Versión'),
            subtitle: Text('0.1.0 (Sprint 6)'),
          ),
          const ListTile(
            title: Text('Autor'),
            subtitle: Text('Audi Rep'),
          ),
          const Divider(),

          // Sección: Acerca de
          _SectionHeader(title: 'Acerca de'),
          const ListTile(
            title: Text('Reproductor de música móvil'),
            subtitle: Text(
              'Construido con Flutter + Dart, just_audio, audio_service, '
              'y puente nativo Kotlin para ecualizador y visualizador.',
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _showSleepTimerDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sleep Timer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SleepTimerOption(
              label: '15 minutos',
              onTap: () {
                ref.read(sleepTimerProvider.notifier).start(SleepTimerMode.minutes15);
                Navigator.of(ctx).pop();
              },
            ),
            _SleepTimerOption(
              label: '30 minutos',
              onTap: () {
                ref.read(sleepTimerProvider.notifier).start(SleepTimerMode.minutes30);
                Navigator.of(ctx).pop();
              },
            ),
            _SleepTimerOption(
              label: '45 minutos',
              onTap: () {
                ref.read(sleepTimerProvider.notifier).start(SleepTimerMode.minutes45);
                Navigator.of(ctx).pop();
              },
            ),
            _SleepTimerOption(
              label: '60 minutos',
              onTap: () {
                ref.read(sleepTimerProvider.notifier).start(SleepTimerMode.minutes60);
                Navigator.of(ctx).pop();
              },
            ),
            const Divider(),
            _SleepTimerOption(
              label: 'Detener ahora',
              onTap: () {
                ref.read(sleepTimerProvider.notifier).stop();
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _SleepTimerOption extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SleepTimerOption({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      onTap: onTap,
    );
  }
}
