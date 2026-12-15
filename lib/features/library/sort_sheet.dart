import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:audi_rep/core/widgets/choice_button.dart';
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ordenar por',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: descending ? 'Descendente' : 'Ascendente',
                          onPressed: () => apply(flipOrder(selected)),
                          icon: Icon(
                            descending
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Chips compactos: las cuatro opciones caben sin desplazar
                    // en cualquier tamaño de letra.
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in sortCriteria)
                          ChoiceButton(
                            label: c.$1,
                            selected: selected == c.$2 || selected == c.$3,
                            onTap: () => apply(defaultOrder(c)),
                          ),
                      ],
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
