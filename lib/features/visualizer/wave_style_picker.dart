import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/features/visualizer/visualizer_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Elección del estilo de onda: una tarjeta por estilo, agrupada en
/// "Reactivas" y "Descanso" para que la hoja no se haga enorme.
///
/// Siempre en rejilla de 3 columnas (Ajustes y hoja del reproductor): así las
/// fichas miden lo mismo y las columnas quedan alineadas en las dos pantallas.
class WaveStylePicker extends ConsumerWidget {
  /// Se llama después de elegir (para cerrar la hoja, por ejemplo).
  final VoidCallback? onSelected;

  const WaveStylePicker({super.key, this.onSelected});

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
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1,
            children: [
              for (final name in entry.value)
                _Reveal(
                  active: name == current,
                  child: _StyleTile(
                  name: name,
                  selected: name == current,
                  rest: entry.key == 'Descanso',
                  onTap: () {
                    ref.read(visualizerStyleProvider.notifier).select(name);
                    onSelected?.call();
                  },
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Desplaza la lista una sola vez hasta la ficha elegida.
class _Reveal extends StatefulWidget {
  final bool active;
  final Widget child;

  const _Reveal({required this.active, required this.child});

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  @override
  void initState() {
    super.initState();
    if (!widget.active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Fila compacta para Ajustes: muestra la onda actual y abre la hoja.
class WaveStyleRow extends ConsumerWidget {
  const WaveStyleRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(visualizerStyleProvider);
    return Material(
      color: AppTheme.cardDarkHover,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(visualizerStyleIcons[current],
            color: AppTheme.primaryLight),
        title: Text(current, style: TextStyle(color: AppTheme.textPrimary)),
        trailing: Icon(Icons.chevron_right_rounded,
            color: AppTheme.textSecondary),
        onTap: () => showWaveStyleSheet(context),
      ),
    );
  }
}

/// Tarjeta de un estilo: icono y nombre centrados en la celda y (en los de
/// descanso) un badge de luna en la esquina.
class _StyleTile extends StatelessWidget {
  final String name;
  final bool selected;
  final bool rest;
  final VoidCallback onTap;

  const _StyleTile({
    required this.name,
    required this.selected,
    required this.rest,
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.primary.withValues(alpha: 0.25)
                // cardDarkHover, no cardDark: en Ajustes la tarjeta ya es
                // cardDark y las fichas quedaban invisibles (solo se veía
                // el borde del seleccionado).
                : AppTheme.cardDarkHover,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          // Centrado en la celda: anclado arriba a la izquierda, la posición
          // dependía del ancho del nombre y cada fila quedaba desalineada.
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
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
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                      height: 1.25,
                    ),
                  ),
                ],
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
  // Padding del contenido de la hoja; se reutiliza para medir el ancho útil.
  const pad = EdgeInsets.fromLTRB(20, 20, 20, 24);
  // En horizontal la hoja es mucho más ancha que en vertical y las fichas
  // cuadradas del selector salen gigantes: se limita el contenido al ancho
  // que tendría en vertical (lado corto - padding) para que midan igual en
  // las dos orientaciones.
  final maxContentWidth =
      MediaQuery.sizeOf(context).shortestSide - pad.horizontal;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.surfaceDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => SafeArea(
      // Tope para que, con tantos estilos, la hoja no tape la pantalla completa.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: pad,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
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
      ),
    ),
  );
}
