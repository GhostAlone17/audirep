import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Elección del estilo de onda: una tarjeta por estilo.
class WaveStylePicker extends ConsumerWidget {
  /// Se llama después de elegir (para cerrar la hoja, por ejemplo).
  final VoidCallback? onSelected;

  const WaveStylePicker({super.key, this.onSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(visualizerStyleProvider);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final name in visualizerStyleNames)
          Semantics(
            button: true,
            selected: name == current,
            label: 'Onda $name',
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                ref.read(visualizerStyleProvider.notifier).select(name);
                onSelected?.call();
              },
              child: Container(
                width: 92,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: name == current
                      ? AppTheme.primary.withValues(alpha: 0.25)
                      : AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: name == current
                        ? AppTheme.primary
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      visualizerStyleIcons[name],
                      color: name == current
                          ? AppTheme.primaryLight
                          : AppTheme.textSecondary,
                      size: 28,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Hoja inferior para cambiar de onda sin salir del reproductor.
void showWaveStyleSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.surfaceDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Estilo de ondas',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            WaveStylePicker(onSelected: () => Navigator.of(sheet).pop()),
          ],
        ),
      ),
    ),
  );
}
