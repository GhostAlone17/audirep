import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/widgets/icon_row.dart';
import 'package:audi_rep/core/widgets/segmented_control.dart';
import 'package:audi_rep/features/library/song_sort.dart';
import 'package:flutter/material.dart';

/// Hoja "Ordenar por" compartida por Biblioteca y Favoritos.
///
/// Estructura con fondo transparente + `ConstrainedBox` al 85 % de la pantalla
/// + `SingleChildScrollView`: el alto lo decide el contenido y, si un tamaño de
/// letra grande no cabe, se desplaza. Antes la última opción ("Duración")
/// quedaba cortada al fondo (ver LECCIONES_ERRORES §8, tanda 9).
///
/// La dirección (arriba/abajo) se cambia con su propio botón dentro de la hoja,
/// y [onSelected] avisa al llamador para que guarde el orden.
void showSortSheet(
  BuildContext context, {
  required SortOrder current,
  required void Function(SortOrder order) onSelected,
}) {
  // Estado local de la hoja: se repinta sola al tocar sin depender de que el
  // llamador reabra el sheet (el `current` del parámetro no cambiaría ya).
  var selected = current;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) {
        void apply(SortOrder order) {
          selected = order;
          setSheetState(() {});
          onSelected(order);
        }

        final matched = sortCriteria.firstWhere(
          (c) => c.$2 == selected || c.$3 == selected,
          orElse: () => sortCriteria.first,
        );
        final descending = matched.$3 == selected;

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
                padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.textSecondary.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Ordenar por',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final c in sortCriteria)
                      SortOptionTile(
                        icon: _icons[c.$2]!,
                        label: c.$1,
                        selected: selected == c.$2 || selected == c.$3,
                        onTap: () => apply(defaultOrder(c)),
                      ),
                    const SizedBox(height: 12),
                    SegmentedControl<bool>(
                      options: const [
                        (false, 'Ascendente', Icons.arrow_upward_rounded),
                        (true, 'Descendente', Icons.arrow_downward_rounded),
                      ],
                      value: descending,
                      onChanged: (wanted) {
                        if (wanted != descending) apply(flipOrder(selected));
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

const Map<SortOrder, IconData> _icons = {
  SortOrder.titleAsc: Icons.sort_by_alpha_rounded,
  SortOrder.artistAsc: Icons.person_rounded,
  SortOrder.dateOldest: Icons.event_rounded,
  SortOrder.durationShort: Icons.timer_rounded,
};

/// Una opción de la hoja "Ordenar por"; la elegida queda resaltada.
class SortOptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SortOptionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? AppTheme.primary.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: IconRow(
              icon: icon,
              title: label,
              trailing: selected
                  ? Icon(Icons.check_rounded, color: AppTheme.primary)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
