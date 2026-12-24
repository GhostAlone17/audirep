import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sección de ajustes de reproducción con diseño moderno.
///
/// Criterio de color de los iconos: `AppTheme.primary` para interruptores
/// (ajustes binarios) y `AppTheme.accent` para lo que abre una hoja o un
/// diálogo. Nunca colores sueltos, así la pantalla entera se lee igual.
class PlaybackSettingsSection extends ConsumerWidget {
  const PlaybackSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keepPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.keepPlaying),
    );

    return Column(
      children: [
        _PlaybackTile(
          icon: Icons.headphones_rounded,
          iconColor: AppTheme.primary,
          title: 'Seguir sonando ante interrupciones',
          subtitle: 'No pausar por avisos ni por otras apps. Al desconectar '
              'los audífonos sí se pausa. Una llamada puede silenciarlo.',
          value: keepPlaying,
          onChanged: (v) => ref
              .read(audioPlayerServiceProvider.notifier)
              .setKeepPlaying(v),
        ),
      ],
    );
  }
}

class _PlaybackTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PlaybackTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primary,
          ),
        ],
      ),
    );
  }
}
