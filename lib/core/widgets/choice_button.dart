import 'package:audi_rep/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Botón de opción único para todos los selectores de la app: modo claro/
/// oscuro, orientación de pantalla completa y preajustes del ecualizador.
///
/// Antes cada selector usaba `ChoiceChip` con su propia configuración y el
/// resultado se veía distinto en cada pantalla. Aquí hay un solo aspecto:
/// rectángulo redondeado, borde sutil cuando no está elegido y relleno de la
/// paleta cuando lo está. Sin palomita para que el ancho no salte al elegir.
class ChoiceButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool selected;

  /// null = deshabilitado (p. ej. preajustes con el ecualizador apagado).
  final VoidCallback? onTap;

  const ChoiceButton({
    super.key,
    this.icon,
    required this.label,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final foreground = selected ? Colors.white : AppTheme.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: icon == null ? 16 : 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: selected ? AppTheme.primary : AppTheme.cardDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppTheme.primary : AppTheme.cardDarkHover,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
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
