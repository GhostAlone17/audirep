import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/player/audio_player_service.dart';
import 'package:audi_rep/features/player/gapless_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sección de ajustes de reproducción con diseño moderno.
class PlaybackSettingsSection extends ConsumerWidget {
  const PlaybackSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(playbackConfigProvider);
    final notifier = ref.read(playbackConfigProvider.notifier);
    final keepPlaying = ref.watch(
      audioPlayerServiceProvider.select((s) => s.keepPlaying),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _PlaybackTile(
            icon: Icons.headphones_rounded,
            iconColor: Colors.greenAccent,
            title: 'Seguir sonando ante interrupciones',
            subtitle: 'No pausar por avisos ni por otras apps. Al desconectar '
                'los audífonos sí se pausa. Una llamada puede silenciarlo.',
            value: keepPlaying,
            onChanged: (v) => ref
                .read(audioPlayerServiceProvider.notifier)
                .setKeepPlaying(v),
          ),
          const Divider(height: 1, indent: 56),
          _PlaybackTile(
            icon: Icons.queue_music_rounded,
            iconColor: AppTheme.primary,
            title: 'Gapless playback',
            subtitle: 'Reproducción continua sin pausas',
            value: config.gaplessEnabled,
            onChanged: (v) => notifier.setGapless(v),
          ),
          const Divider(height: 1, indent: 56),
          _PlaybackTile(
            icon: Icons.swap_horiz_rounded,
            iconColor: AppTheme.accent,
            title: 'Crossfade',
            subtitle: 'Transición suave entre canciones',
            value: config.crossfadeEnabled,
            onChanged: (v) => notifier.setCrossfade(v),
          ),
          if (config.crossfadeEnabled) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 4, 20, 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Duración',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '${config.crossfadeDuration.inSeconds}s',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 1, indent: 56),
          _PlaybackTile(
            icon: Icons.volume_up_rounded,
            iconColor: Colors.orangeAccent,
            title: 'Normalización',
            subtitle: 'Nivelar volumen entre canciones',
            value: config.normalizeVolume,
            onChanged: (v) => notifier.setNormalize(v),
          ),
        ],
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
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
