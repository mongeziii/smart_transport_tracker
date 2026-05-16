import 'package:latlong2/latlong.dart';

import '../maps/route_path_interpolation.dart';
import '../models/vehicle.dart';

/// Simulates GPS movement along route polylines (Flutter equivalent of
/// a `useVehicleSimulation` hook: fixed-interval ticks + path interpolation).
class VehicleSimulationService {
  VehicleSimulationService._();
  static final VehicleSimulationService instance = VehicleSimulationService._();

  static const tickInterval = Duration(seconds: 1);

  final RoutePathInterpolation _path = const RoutePathInterpolation();
  final Map<String, double> _progress = {};

  void reset() => _progress.clear();

  /// Loads `route_progress` from Supabase vehicle rows.
  void seedFromVehicles(List<Vehicle> vehicles) {
    for (final v in vehicles) {
      final p = v.routeProgress;
      if (p != null) {
        _progress[v.id] = p.clamp(0.0, 1.0);
      }
    }
  }

  /// Keeps client simulation aligned after a realtime / fetch update.
  void applyServerVehicle(Vehicle v) {
    final p = v.routeProgress;
    if (p != null) {
      _progress[v.id] = p.clamp(0.0, 1.0);
    }
  }

  /// Advances each active vehicle along its route polyline by speed × Δt.
  List<Vehicle> tick({
    required List<Vehicle> vehicles,
    required Map<String, List<LatLng>> polylinesByRouteId,
  }) {
    return vehicles.map((v) {
      if (v.status != VehicleStatus.active) return v;
      final routeId = v.routeId?.trim();
      if (routeId == null || routeId.isEmpty) return v;

      final path = polylinesByRouteId[routeId];
      if (path == null || path.length < 2) return v;

      final totalM = _path.polylineLengthM(path);
      if (totalM <= 0) return v;

      final pos = LatLng(v.latitude, v.longitude);
      var progress = _progress[v.id] ??
          v.routeProgress?.clamp(0.0, 1.0) ??
          _path.progressForPosition(path, pos);
      _progress[v.id] = progress;

      final speedKmh = v.speed > 0 ? v.speed : 40;
      final speedMs = speedKmh / 3.6;
      final dt = tickInterval.inMilliseconds / 1000.0;
      progress = (progress + (speedMs * dt) / totalM) % 1.0;
      _progress[v.id] = progress;

      final simulated = _path.pointAtProgress(path, progress);
      final heading = _path.bearingAtProgress(path, progress);

      return v.copyWith(
        latitude: simulated.latitude,
        longitude: simulated.longitude,
        heading: heading,
        updatedAt: DateTime.now(),
      );
    }).toList();
  }
}
