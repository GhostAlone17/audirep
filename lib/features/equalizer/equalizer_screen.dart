import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EqualizerScreen extends ConsumerStatefulWidget {
  const EqualizerScreen({super.key});

  @override
  ConsumerState<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends ConsumerState<EqualizerScreen> {
  final List<String> _presets = [
    'Personalizado',
    'Bajos',
    'Rock',
    'Pop',
    'Jazz',
    'Clásica',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(equalizerProvider.notifier).init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(equalizerProvider);

    if (!state.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ecualizador'),
        centerTitle: true,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Adaptar diseño según ancho de pantalla
          final isWide = constraints.maxWidth > 600;
          final padding = isWide ? 32.0 : 16.0;

          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Presets
                const Text(
                  'Presets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _presets.map((p) {
                    return ChoiceChip(
                      label: Text(p),
                      selected: false,
                      onSelected: (_) =>
                          ref.read(equalizerProvider.notifier).applyPreset(p),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Bass Boost
                const Text(
                  'Bass Boost',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Activado'),
                    Switch(
                      value: state.bassBoostEnabled,
                      onChanged: (_) =>
                          ref.read(equalizerProvider.notifier).toggleBassBoost(),
                    ),
                  ],
                ),
                Slider(
                  value: state.bassBoostStrength.toDouble(),
                  min: 0,
                  max: 1000,
                  divisions: 20,
                  label: '${state.bassBoostStrength}',
                  onChanged: (v) => ref
                      .read(equalizerProvider.notifier)
                      .setBassBoostStrength(v.round()),
                ),
                const SizedBox(height: 24),

                // Virtualizer
                const Text(
                  'Virtualizer (audio espacial)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Activado'),
                    Switch(
                      value: state.virtualizerEnabled,
                      onChanged: (_) => ref
                          .read(equalizerProvider.notifier)
                          .toggleVirtualizer(),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bandas
                Text(
                  'Bandas (${state.bandCount})',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Arrastra cada slider para ajustar frecuencias',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 12),
                ...List.generate(state.bandCount, (index) {
                  final minDb = state.bandRange.first / 100.0;
                  final maxDb = state.bandRange.last / 100.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Banda ${index + 1}'),
                            Text(
                              '${state.bandLevelsDb[index].toStringAsFixed(1)} dB',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        Slider(
                          value: state.bandLevelsDb[index],
                          min: minDb,
                          max: maxDb,
                          divisions: 60,
                          label: state.bandLevelsDb[index].toStringAsFixed(1),
                          onChanged: (v) => ref
                              .read(equalizerProvider.notifier)
                              .setBandLevel(index, v),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}
