import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../format.dart';

/// Precio a la izquierda y distancia a la derecha, siempre en la misma línea:
/// si falta sitio, lo que se parte es el texto del precio. Con letra muy
/// grande la distancia va debajo, alineada con el precio.
class PrecioConDistancia extends StatelessWidget {
  const PrecioConDistancia({super.key, required this.precio, required this.km});

  final Widget precio;
  final double? km;

  @override
  Widget build(BuildContext context) {
    if (km == null) return precio;
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          precio,
          const SizedBox(height: 8),
          _DistanciaDestacada(km: km!, alFinal: false),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: precio),
        const SizedBox(width: 12),
        _DistanciaDestacada(km: km!, alFinal: true),
      ],
    );
  }
}

class _DistanciaDestacada extends StatelessWidget {
  const _DistanciaDestacada({required this.km, required this.alFinal});

  final double km;
  final bool alFinal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final texto = decimal(km, 1);
    return Semantics(
      label: l10n.stationStraightLineKm(texto),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alFinal
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            '$texto km',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            l10n.stationStraightLineCaption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
