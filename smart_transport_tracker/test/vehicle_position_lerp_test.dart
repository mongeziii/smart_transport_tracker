import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:smart_transport_tracker/maps/vehicle_position_lerp.dart';
import 'package:smart_transport_tracker/models/vehicle.dart';

Vehicle _v(
  String id,
  double lat,
  double lng, {
  double speed = 40,
}) {
  return Vehicle(
    id: id,
    plateNumber: 'TEST',
    transportType: TransportType.bus,
    driverName: 'Test',
    occupancy: Occupancy.low,
    speed: speed,
    status: VehicleStatus.active,
    latitude: lat,
    longitude: lng,
  );
}

void main() {
  test('VehiclePositionLerper interpolates toward new fix', () {
    final lerper = VehiclePositionLerper(duration: const Duration(seconds: 1));
    final t0 = 1000000;
    lerper.sync([_v('a', -29.0, 31.0)], t0);
    expect(lerper.positionForId('a', t0), const LatLng(-29.0, 31.0));

    lerper.sync([_v('a', -29.01, 31.02)], t0);
    final mid = lerper.positionForId('a', t0 + 500);
    expect(mid.latitude, lessThan(-29.0));
    expect(mid.latitude, greaterThan(-29.01));
    expect(mid.longitude, greaterThan(31.0));
    expect(mid.longitude, lessThan(31.02));

    expect(
      lerper.positionForId('a', t0 + 1200),
      const LatLng(-29.01, 31.02),
    );
  });
}
