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
      routeId: routeId,
    );
  }

  /// Convenience overload for [AACIDecisionEngine] which passes a
  /// pre-filtered vehicle list extracted from [AACIContext].
  DelayPrediction predictFromContext({
    required String routeId,
    required List<Vehicle> vehiclesOnRoute,
    Weather? weather,
  }) =>
      predictForRoute(
        routeId: routeId,
        vehiclesOnRoute: vehiclesOnRoute,
        weather: weather,
      );

  DelayPrediction quickHomeCardPrediction({Weather? weather}) {
    return DemoDataService.instance.predict(
      averageSpeed: 32,
      occupancy: Occupancy.medium,
      weatherCondition: weather?.condition,
    );
  }
}
