import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/equalizer/equalizer_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ecualizador con diseño moderno y sliders mejorados.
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

  final List<String> _frequencies = [
    '60',
    '230',
    '910',
    '3k',
    '14k',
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
        backgroundColor: AppTheme.bgDark,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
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
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppTheme.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'Ecualizador',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                // Switch de encendido
                Container(
                  decoration: BoxDecoration(
                    color: state.isEnabled
                        ? AppTheme.primary.withOpacity(0.15)
                        : AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Switch(
                    value: state.isEnabled,
                    onChanged: (v) =>
                        ref.read(equalizerProvider.notifier).setEnabled(v),
                    activeColor: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              state.sessionId != null
                  ? 'Conectado al reproductor'
                  : 'Activa la reproducción para usar el ecualizador',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 28),

            // ── Presets ──
            const Text(
              'Preajustes',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _presets.length,
                itemBuilder: (context, index) {
                  final name = _presets[index];
                  final isSelected = state.presetName == name;
                  return GestureDetector(
                    onTap: () =>
                        ref.read(equalizerProvider.notifier).applyPreset(name),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primary
                            : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          name,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),

            // ── Bandas ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Text(
                    'Bandas de frecuencia',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 180,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(state.bands.length, (i) {
                        final bandLevel = state.bands[i].round();
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${bandLevel > 0 ? '+' : ''}$bandLevel',
                              style: TextStyle(
                                color: bandLevel > 0
                                    ? AppTheme.accent
                                    : bandLevel < 0
                                        ? Colors.orangeAccent
                                        : AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            RotatedBox(
                              quarterTurns: -1,
                              child: SizedBox(
                                height: 120,
                                width: 40,
                                child: Slider(
                                  value: state.bands[i].clamp(-600, 600).toDouble(),
                                  min: -600,
                                  max: 600,
                                  divisions: 24,
                                  onChanged: state.isEnabled
                                      ? (v) => ref
                                          .read(equalizerProvider.notifier)
                                          .setBandLevel(i, v)
                                      : null,
                                  activeColor: AppTheme.primary,
                                  inactiveColor: AppTheme.cardDarkHover,
                                ),
                              ),
                            ),
                            Text(
                              _frequencies[i],
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Intensidad virtual ──
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: AppTheme.accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Intensidad virtual',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Realce grave y agudos',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Slider(
                    value: state.strength.toDouble(),
                    min: 0,
                    max: 1000,
                    onChanged: state.isEnabled
                        ? (v) =>
                            ref.read(equalizerProvider.notifier).setStrength(v.round())
                        : null,
                    activeColor: AppTheme.accent,
                    inactiveColor: AppTheme.cardDarkHover,
                  ),
                  Center(
                    child: Text(
                      '${(state.strength / 10).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: AppTheme.accent,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Reset ──
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => ref.read(equalizerProvider.notifier).reset(),
                icon: const Icon(Icons.refresh_rounded,
                    color: AppTheme.textSecondary, size: 20),
                label: const Text(
                  'Restablecer valores',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.cardDarkHover),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
