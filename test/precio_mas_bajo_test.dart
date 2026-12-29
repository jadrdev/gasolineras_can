import 'package:flutter_test/flutter_test.dart';
import 'package:gasolineras_can/features/gasolineras/data/precio_mas_bajo.dart';
import 'package:gasolineras_can/features/gasolineras/fuel_colors.dart';
import 'package:gasolineras_can/features/gasolineras/models/gas_station.dart';
import 'support/stations.dart';

GasStation estacion(int id, Object? precio, String fecha) =>
    GasStation.fromJson({
      ...stationJson(id: id),
      'Gasolina95': precio,
      'lastUpdate': fecha,
    });

void main() {
  final now = DateTime(2026, 12, 29, 12);
  Set<int> ids(List<GasStation> s) =>
      idsPrecioMasBajo(s, FuelType.g95, now: now);

  test('Marks the lowest price, including ties', () {
    expect(
      ids([
        estacion(1, 1.30, '2026-12-28 00:00:00'),
        estacion(2, 1.20, '2026-12-27 00:00:00'),
        estacion(3, 1.20, '2026-12-28 00:00:00'),
        estacion(4, null, '2026-12-28 00:00:00'),
      ]),
      {2, 3},
    );
  });

  test('An outdated price is never highlighted', () {
    expect(
      ids([
        estacion(1, 1.10, '2026-11-06 15:57:00'),
        estacion(2, 1.20, '2026-12-27 00:00:00'),
        estacion(3, 1.40, '2026-12-27 00:00:00'),
      ]),
      {2},
    );
  });

  test('Nothing is highlighted without a real comparison', () {
    expect(ids([]), isEmpty);
    expect(ids([estacion(1, 1.20, '2026-12-28 00:00:00')]), isEmpty);
    expect(
      ids([
        estacion(1, 1.20, '2026-12-28 00:00:00'),
        estacion(2, 1.20, '2026-12-28 00:00:00'),
      ]),
      isEmpty,
    );
  });
}
