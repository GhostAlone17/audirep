import 'package:audi_rep/features/player/gapless_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sección de ajustes de reproducción (gapless, crossfade, normalización).
class PlaybackSettingsSection extends ConsumerWidget {
  const PlaybackSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(playbackConfigProvider);
    final notifier = ref.read(playbackConfigProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            'Reproducción',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SwitchListTile(
          title: const Text('Gapless playback'),
          subtitle: const Text('Reproducción continua sin pausas'),
          value: config.gaplessEnabled,
          onChanged: (_) => notifier.toggleGapless(),
        ),
        SwitchListTile(
          title: const Text('Crossfade'),
          subtitle: Text(
            config.crossfadeEnabled
                ? 'Mezcla entre canciones (${config.crossfadeDuration.inSeconds}s)'
                : 'Desactivado',
          ),
          value: config.crossfadeEnabled,
          onChanged: (_) => notifier.toggleCrossfade(),
        ),
        if (config.crossfadeEnabled)
          ListTile(
            title: const Text('Duración del crossfade'),
            subtitle: Slider(
              value: config.crossfadeDuration.inSeconds.toDouble(),
              min: 2,
              max: 12,
              divisions: 10,
              label: '${config.crossfadeDuration.inSeconds}s',
              onChanged: (v) =>
                  notifier.setCrossfadeDuration(Duration(seconds: v.round())),
            ),
          ),
        SwitchListTile(
          title: const Text('Normalizar volumen'),
          subtitle: const Text('Iguala el volumen entre canciones'),
          value: config.normalizeVolume,
          onChanged: (_) => notifier.toggleNormalizeVolume(),
        ),
      ],
    );
  }
}
