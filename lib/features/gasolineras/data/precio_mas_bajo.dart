import 'package:gasolineras_can/features/gasolineras/fuel_colors.dart';
import 'package:gasolineras_can/features/gasolineras/models/gas_station.dart';

/// Un precio con más días que estos no se destaca: puede haber cambiado. Es el
/// mismo límite que usan la web y la publicación diaria.
const diasPrecioFiable = 14;

/// Ids de las gasolineras con el precio más bajo de [stations]. Puede haber
/// varias empatadas; si todas cuestan lo mismo no se destaca ninguna.
Set<int> idsPrecioMasBajo(
  Iterable<GasStation> stations,
  FuelType fuel, {
  DateTime? now,
}) {
  final limite = (now ?? DateTime.now()).subtract(
    const Duration(days: diasPrecioFiable),
  );
  final conPrecio = stations.where((s) => s.priceFor(fuel) != null).toList();
  final fiables = conPrecio
      .where((s) => s.lastUpdate != null && !s.lastUpdate!.isBefore(limite))
      .toList();
  if (fiables.isEmpty) return {};
  final minimo = fiables
      .map((s) => s.priceFor(fuel)!)
      .reduce((a, b) => a < b ? a : b);
  if (conPrecio.every((s) => s.priceFor(fuel) == minimo)) return {};
  return {
    for (final s in fiables)
      if (s.priceFor(fuel) == minimo) s.id,
  };
}
