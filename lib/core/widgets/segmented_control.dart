import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Selector segmentado de ancho completo, con el mismo aspecto que el de modo
/// claro/oscuro de Ajustes. [value] null = ninguno elegido.
class SegmentedControl<T> extends StatelessWidget {
  final List<(T, String, IconData?)> options;
  final T? value;
  final ValueChanged<T> onChanged;

  const SegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardDarkHover.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppTheme.cardDarkHover, width: 1.5),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final (optionValue, label, icon) in options)
            Expanded(child: _segment(optionValue, label, icon)),
        ],
      ),
    );
  }

  Widget _segment(T optionValue, String label, IconData? icon) {
    final selected = optionValue == value;
    final color = selected ? Colors.white : AppTheme.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => onChanged(optionValue),
        child: Ink(
          color: selected ? AppTheme.primary : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
