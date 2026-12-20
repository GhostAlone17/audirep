import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Elección del estilo de onda: una tarjeta por estilo, agrupada en
/// "Clásicos" y "Para descanso" para que la hoja no se haga enorme.
class WaveStylePicker extends ConsumerWidget {
  /// Se llama después de elegir (para cerrar la hoja, por ejemplo).
  final VoidCallback? onSelected;

  /// Rejilla de 3 columnas simétricas (Ajustes) o fila flexible (hoja).
  final bool grid3;

  const WaveStylePicker({super.key, this.onSelected, this.grid3 = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(visualizerStyleProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in visualizerStyleGroups.entries) ...[
          Padding(
            padding: EdgeInsets.only(
              top: entry.key == visualizerStyleGroups.keys.first ? 0 : 18,
              bottom: 10,
            ),
            child: Row(
              children: [
                Text(
                  // Mayúsculas, como en el boceto (.sh-grp).
                  entry.key.toUpperCase(),
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Divider(height: 1)),
              ],
            ),
          ),
          if (grid3)
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
              children: [
                for (final name in entry.value)
                  _StyleTile(
                    name: name,
                    selected: name == current,
                    rest: entry.key == 'Para descanso',
                    onTap: () {
                      ref.read(visualizerStyleProvider.notifier).select(name);
                      onSelected?.call();
                    },
                  ),
              ],
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final name in entry.value)
                  _StyleTile(
                    name: name,
                    selected: name == current,
                    rest: entry.key == 'Para descanso',
                    width: 92,
                    onTap: () {
                      ref.read(visualizerStyleProvider.notifier).select(name);
                      onSelected?.call();
                    },
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

/// Tarjeta de un estilo: icono, nombre centrado y (en los de descanso) un
/// badge de luna en la esquina.
class _StyleTile extends StatelessWidget {
  final String name;
  final bool selected;
  final bool rest;
  final double? width;
  final VoidCallback onTap;

  const _StyleTile({
    required this.name,
    required this.selected,
    required this.rest,
    this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Onda $name',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.primary.withValues(alpha: 0.25)
                : AppTheme.cardDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      visualizerStyleIcons[name],
                      color: selected
                          ? AppTheme.primaryLight
                          : AppTheme.textSecondary,
                      size: 28,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (rest)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(
                    Icons.nightlight_round,
                    size: 13,
                    color: AppTheme.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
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
      // Tope para que, con 17 estilos, la hoja no tape la pantalla completa.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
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
    ),
  );
}
