import '../models/delay_prediction.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';
import 'demo_data_service.dart';

/// Wrapper service that exposes the rule-based prediction engine.
///
/// Lives behind its own service so a future ML model can be
/// swapped in without changing call sites.
class AIPredictionService {
  AIPredictionService._();
  static final AIPredictionService instance = AIPredictionService._();

  DelayPrediction predictForRoute({
    required String routeId,
    required List<Vehicle> vehiclesOnRoute,
    Weather? weather,
  }) {
    final activeVehicles = vehiclesOnRoute
        .where((v) => v.status == VehicleStatus.active)
        .toList();

    final avgSpeed = activeVehicles.isEmpty
        ? 30.0
        : activeVehicles.map((v) => v.speed).reduce((a, b) => a + b) /
            activeVehicles.length;

    Occupancy worstOccupancy = Occupancy.low;
    for (final v in activeVehicles) {
      if (v.occupancy.index > worstOccupancy.index) {
        worstOccupancy = v.occupancy;
      }
    }

    return DemoDataService.instance.predict(
      averageSpeed: avgSpeed,
      occupancy: worstOccupancy,
      weatherCondition: weather?.condition,
      rainMm: weather?.rainMm ?? 0,
      windSpeed: weather?.windSpeed ?? 0,
      routeId: routeId,
    );
  }

  DelayPrediction quickHomeCardPrediction({Weather? weather}) {
    return DemoDataService.instance.predict(
      averageSpeed: 32,
      occupancy: Occupancy.medium,
      weatherCondition: weather?.condition,
      rainMm: weather?.rainMm ?? 0,
      windSpeed: weather?.windSpeed ?? 0,
    );
  }

  /// Home / map card: blends live fleet telemetry with weather.
  DelayPrediction fleetWidePrediction({
    required Weather weather,
    required List<Vehicle> vehicles,
  }) {
    final active =
        vehicles.where((v) => v.status == VehicleStatus.active).toList();
    final avgSpeed = active.isEmpty
        ? 32.0
        : active.map((v) => v.speed).reduce((a, b) => a + b) / active.length;
    var worstOccupancy = Occupancy.low;
    for (final v in active) {
      if (v.occupancy.index > worstOccupancy.index) {
        worstOccupancy = v.occupancy;
      }
    }
    return DemoDataService.instance.predict(
      averageSpeed: avgSpeed,
      occupancy: worstOccupancy,
      weatherCondition: weather.condition,
      rainMm: weather.rainMm,
      windSpeed: weather.windSpeed,
    );
  }

  /// Map marker cue: which live vehicles should show delay emphasis.
  bool vehicleShowsDelayRisk(Vehicle v, DelayPrediction p) {
    if (v.status != VehicleStatus.active) return false;
    return switch (p.level) {
      DelayLevel.onTime => false,
      DelayLevel.minor => v.occupancy == Occupancy.high,
      DelayLevel.moderate => true,
      DelayLevel.severe => true,
    };
  }
}
