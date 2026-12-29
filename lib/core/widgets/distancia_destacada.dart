import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../format.dart';

/// Distancia grande, para ponerla a la derecha del precio en las listas.
class DistanciaDestacada extends StatelessWidget {
  const DistanciaDestacada({super.key, required this.km});

  final double km;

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
        crossAxisAlignment: CrossAxisAlignment.end,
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
