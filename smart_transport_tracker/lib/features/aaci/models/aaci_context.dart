import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

import '../../../models/transport_models.dart';
import '../../../models/vehicle.dart';
import 'adaptive_mode.dart';

enum NetworkQuality { excellent, good, poor, none }

extension NetworkQualityX on NetworkQuality {
  String get label => switch (this) {
        NetworkQuality.excellent => 'Excellent',
        NetworkQuality.good => 'Good',
        NetworkQuality.poor => 'Poor',
        NetworkQuality.none => 'No connection',
      };

  bool get hasConnection => this != NetworkQuality.none;
}

/// Snapshot of all 10 AACI context signals at a single point in time.
/// Ephemeral — never persisted to Hive or Supabase (privacy by design).
class AACIContext extends Equatable {
  const AACIContext({
    required this.capturedAt,
    required this.location,
    required this.weather,
    required this.nearbyVehicles,
    required this.activeAlertCount,
    required this.batteryPercent,
    required this.networkQuality,
    required this.isPeakHour,
    required this.averageRouteSpeed,
    required this.dominantOccupancy,
    required this.historicalDelayScore,
    required this.currentMode,
  });

  // Signal 1+2: Location & traffic proxy
  final LatLng location;
  final List<Vehicle> nearbyVehicles;
  final double averageRouteSpeed; // km/h

  // Signal 3+4: Weather
  final Weather weather;

  // Signal 5+10: User history & behavioral patterns
  final double historicalDelayScore; // 0–100; higher = more historical delays

  // Signal 6: Battery
  final int batteryPercent; // 0–100; -1 = unknown (desktop/web)

  // Signal 7: Network quality
  final NetworkQuality networkQuality;

  // Signal 8: Peak hour
  final bool isPeakHour;

  // Signal 9: Crowdedness
  final Occupancy dominantOccupancy;

  // Active disruption count
  final int activeAlertCount;

  // Current adaptive mode
  final AdaptiveMode currentMode;

  final DateTime capturedAt;

  bool get isLowBattery => batteryPercent > 0 && batteryPercent <= 15;
  bool get hasNoConnection => networkQuality == NetworkQuality.none;
  bool get hasPoorConnection => networkQuality == NetworkQuality.poor;

  bool get isRainy {
    final cond = weather.condition.toLowerCase();
    return cond.contains('rain') ||
        cond.contains('storm') ||
        cond.contains('drizzle');
  }

  @override
  List<Object?> get props => [
        capturedAt,
        batteryPercent,
        networkQuality,
        isPeakHour,
        averageRouteSpeed,
        dominantOccupancy,
        historicalDelayScore,
        currentMode,
        weather.condition,
        nearbyVehicles.length,
        activeAlertCount,
      ];
}
