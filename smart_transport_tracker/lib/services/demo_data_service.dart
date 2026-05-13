import 'dart:math';

import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../models/delay_prediction.dart';
import '../models/transport_models.dart';
import '../models/vehicle.dart';

/// Provides realistic demo data for screens when Supabase isn't
/// configured (i.e., demo mode) or while offline.
///
/// All coordinates centre around Durban, South Africa.
class DemoDataService {
  DemoDataService._();
  static final DemoDataService instance = DemoDataService._();

  final _uuid = const Uuid();
  final _rand = Random();

  // ---- Stops ----------------------------------------------------------------

  late final List<TransportStop> _stops = [
    const TransportStop(
      id: 'stop_1',
      name: 'Durban Station',
      latitude: -29.8579,
      longitude: 31.0292,
      address: 'NMR Avenue, Durban',
      routeIds: ['route_1', 'route_2'],
    ),
    const TransportStop(
      id: 'stop_2',
      name: 'uShaka Marine',
      latitude: -29.8676,
      longitude: 31.0440,
      address: '1 King Shaka Ave',
      routeIds: ['route_1'],
    ),
    const TransportStop(
      id: 'stop_3',
      name: 'Gateway Mall',
      latitude: -29.7257,
      longitude: 31.0697,
      address: '1 Palm Boulevard, Umhlanga',
      routeIds: ['route_2', 'route_3'],
    ),
    const TransportStop(
      id: 'stop_4',
      name: 'UKZN Howard College',
      latitude: -29.8662,
      longitude: 30.9777,
      address: 'King George V Ave',
      routeIds: ['route_3'],
    ),
    const TransportStop(
      id: 'stop_5',
      name: 'Pavilion Mall',
      latitude: -29.8194,
      longitude: 30.9252,
      address: 'Jack Martens Drive',
      routeIds: ['route_4'],
    ),
    const TransportStop(
      id: 'stop_6',
      name: 'Workshop Mall',
      latitude: -29.8556,
      longitude: 31.0214,
      address: '99 Samora Machel St',
      routeIds: ['route_1', 'route_4'],
    ),
    const TransportStop(
      id: 'stop_7',
      name: 'King Shaka Airport',
      latitude: -29.6144,
      longitude: 31.1197,
      address: 'La Mercy',
      routeIds: ['route_2'],
    ),
    const TransportStop(
      id: 'stop_8',
      name: 'Berea Centre',
      latitude: -29.8466,
      longitude: 31.0019,
      address: 'Berea Road',
      routeIds: ['route_3', 'route_4'],
    ),
  ];

  List<TransportStop> get stops => List.unmodifiable(_stops);

  // ---- Routes ---------------------------------------------------------------

  late final List<TransportRoute> _routes = [
    TransportRoute(
      id: 'route_1',
      name: 'CBD ↔ uShaka',
      origin: 'Durban Station',
      destination: 'uShaka Marine',
      transportType: 'minibus',
      distanceKm: 3.2,
      estimatedMinutes: 14,
      fare: 14.00,
      polyline: const [
        LatLng(-29.8579, 31.0292),
        LatLng(-29.8624, 31.0360),
        LatLng(-29.8676, 31.0440),
      ],
    ),
    TransportRoute(
      id: 'route_2',
      name: 'CBD ↔ Gateway',
      origin: 'Durban Station',
      destination: 'Gateway Mall',
      transportType: 'bus',
      distanceKm: 18.5,
      estimatedMinutes: 35,
      fare: 28.00,
      polyline: const [
        LatLng(-29.8579, 31.0292),
        LatLng(-29.8000, 31.0500),
        LatLng(-29.7600, 31.0600),
        LatLng(-29.7257, 31.0697),
      ],
    ),
    TransportRoute(
      id: 'route_3',
      name: 'UKZN ↔ Berea',
      origin: 'UKZN Howard College',
      destination: 'Berea Centre',
      transportType: 'taxi',
      distanceKm: 4.6,
      estimatedMinutes: 18,
      fare: 16.00,
      polyline: const [
        LatLng(-29.8662, 30.9777),
        LatLng(-29.8550, 30.9900),
        LatLng(-29.8466, 31.0019),
      ],
    ),
    TransportRoute(
      id: 'route_4',
      name: 'Pavilion ↔ CBD',
      origin: 'Pavilion Mall',
      destination: 'Workshop Mall',
      transportType: 'rapid',
      distanceKm: 12.4,
      estimatedMinutes: 24,
      fare: 22.00,
      polyline: const [
        LatLng(-29.8194, 30.9252),
        LatLng(-29.8400, 30.9700),
        LatLng(-29.8556, 31.0214),
      ],
    ),
  ];

  List<TransportRoute> get routes => List.unmodifiable(_routes);

  // ---- Vehicles -------------------------------------------------------------

  late List<Vehicle> _vehicles = _seedVehicles();

  List<Vehicle> _seedVehicles() {
    final now = DateTime.now();
    return [
      Vehicle(
        id: 'veh_1',
        plateNumber: 'ND 123 GP',
        transportType: TransportType.minibus,
        driverName: 'Sipho M.',
        occupancy: Occupancy.medium,
        speed: 38,
        status: VehicleStatus.active,
        routeId: 'route_1',
        routeName: 'CBD ↔ uShaka',
        latitude: -29.8624,
        longitude: 31.0360,
        heading: 120,
        updatedAt: now,
      ),
      Vehicle(
        id: 'veh_2',
        plateNumber: 'ND 987 KZ',
        transportType: TransportType.bus,
        driverName: 'Thandi N.',
        occupancy: Occupancy.high,
        speed: 52,
        status: VehicleStatus.active,
        routeId: 'route_2',
        routeName: 'CBD ↔ Gateway',
        latitude: -29.7900,
        longitude: 31.0520,
        heading: 25,
        updatedAt: now,
      ),
      Vehicle(
        id: 'veh_3',
        plateNumber: 'ND 444 ZN',
        transportType: TransportType.taxi,
        driverName: 'Mandla P.',
        occupancy: Occupancy.low,
        speed: 28,
        status: VehicleStatus.active,
        routeId: 'route_3',
        routeName: 'UKZN ↔ Berea',
        latitude: -29.8550,
        longitude: 30.9900,
        heading: 60,
        updatedAt: now,
      ),
      Vehicle(
        id: 'veh_4',
        plateNumber: 'ND 555 PV',
        transportType: TransportType.rapid,
        driverName: 'Ayanda K.',
        occupancy: Occupancy.medium,
        speed: 64,
        status: VehicleStatus.active,
        routeId: 'route_4',
        routeName: 'Pavilion ↔ CBD',
        latitude: -29.8400,
        longitude: 30.9700,
        heading: 110,
        updatedAt: now,
      ),
      Vehicle(
        id: 'veh_5',
        plateNumber: 'ND 222 TX',
        transportType: TransportType.taxi,
        driverName: 'Bongani Z.',
        occupancy: Occupancy.low,
        speed: 0,
        status: VehicleStatus.idle,
        routeId: 'route_1',
        routeName: 'CBD ↔ uShaka',
        latitude: -29.8579,
        longitude: 31.0292,
        heading: 0,
        updatedAt: now,
      ),
    ];
  }

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// Simulate a small location/state update for every active vehicle
  /// so the live map feels alive.
  List<Vehicle> tickVehiclePositions() {
    _vehicles = _vehicles.map((v) {
      if (v.status != VehicleStatus.active) return v;
      final stepLat = (_rand.nextDouble() - 0.5) * 0.0015;
      final stepLng = (_rand.nextDouble() - 0.5) * 0.0015;
      return v.copyWith(
        latitude: v.latitude + stepLat,
        longitude: v.longitude + stepLng,
        heading: (v.heading + (_rand.nextDouble() - 0.5) * 8) % 360,
        speed: (v.speed + (_rand.nextDouble() - 0.5) * 6).clamp(5, 90),
        updatedAt: DateTime.now(),
      );
    }).toList();
    return vehicles;
  }

  // ---- Alerts ---------------------------------------------------------------

  List<TransportAlert> alerts() {
    final now = DateTime.now();
    return [
      TransportAlert(
        id: 'alert_1',
        title: 'Heavy traffic on M4',
        message: 'Slow-moving traffic between CBD and Umhlanga. Expect delays.',
        severity: AlertSeverity.warning,
        routeId: 'route_2',
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
      TransportAlert(
        id: 'alert_2',
        title: 'Service running smoothly',
        message: 'All UKZN ↔ Berea vehicles are on schedule.',
        severity: AlertSeverity.info,
        routeId: 'route_3',
        createdAt: now.subtract(const Duration(minutes: 42)),
      ),
      TransportAlert(
        id: 'alert_3',
        title: 'Roadworks notice',
        message:
            'Lane closure on Jack Martens Drive until 18:00. Use alternate route.',
        severity: AlertSeverity.danger,
        routeId: 'route_4',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    ];
  }

  // ---- AI prediction --------------------------------------------------------

  DelayPrediction predict({
    required double averageSpeed,
    required Occupancy occupancy,
    required String? weatherCondition,
    String? routeId,
  }) {
    // Rule-based weighted score in [0, 100].
    var score = 0.0;

    final hour = DateTime.now().hour;
    final isPeak = AppConstants.peakHoursMorning.contains(hour) ||
        AppConstants.peakHoursEvening.contains(hour);
    if (isPeak) score += 35;

    if (averageSpeed < 20) {
      score += 30;
    } else if (averageSpeed < 35) {
      score += 18;
    } else if (averageSpeed < 50) {
      score += 8;
    }

    score += switch (occupancy) {
      Occupancy.low => 0,
      Occupancy.medium => 8,
      Occupancy.high => 15,
    };

    final weather = weatherCondition?.toLowerCase() ?? '';
    if (weather.contains('rain') ||
        weather.contains('storm') ||
        weather.contains('snow')) {
      score += 18;
    } else if (weather.contains('cloud') || weather.contains('mist')) {
      score += 5;
    }

    // Route congestion factor (deterministic per route id).
    if (routeId != null) {
      final hash = routeId.hashCode.abs() % 10;
      score += hash * 1.2;
    }

    score = score.clamp(0, 100).toDouble();

    final level = switch (score) {
      < 20 => DelayLevel.onTime,
      < 45 => DelayLevel.minor,
      < 70 => DelayLevel.moderate,
      _ => DelayLevel.severe,
    };

    final delayMinutes = (score / 8).round();

    final factors = <String>[
      if (isPeak) 'Peak-hour congestion',
      if (averageSpeed < 30) 'Low average road speed',
      if (occupancy == Occupancy.high) 'High vehicle occupancy',
      if (weather.contains('rain')) 'Rainy weather',
      if (factors_isEmpty(score)) 'Smooth conditions detected',
    ];

    final recommendation = switch (level) {
      DelayLevel.onTime =>
        "You're good to go — vehicles on this route are running on time.",
      DelayLevel.minor =>
        'Expect a small delay (~$delayMinutes min). Plan for a short buffer.',
      DelayLevel.moderate =>
        'Traffic is building up. Consider leaving a bit earlier or trying an alternate route.',
      DelayLevel.severe =>
        'Significant delays expected (~$delayMinutes min). An alternative mode may save time.',
    };

    final confidence = (0.6 + (score / 250)).clamp(0.6, 0.95);

    return DelayPrediction(
      delayMinutes: delayMinutes,
      delayPercentage: score,
      confidence: confidence,
      level: level,
      recommendation: recommendation,
      factors: factors,
      generatedAt: DateTime.now(),
    );
  }

  bool factors_isEmpty(double score) => score < 12;

  // ---- Misc helpers ---------------------------------------------------------

  String generateTicketCode() => 'TKT-${_uuid.v4().substring(0, 12).toUpperCase()}';

  /// Suggest dummy locations for the search-as-you-type screens.
  List<String> suggestPlaces(String query) {
    final all = [
      ..._stops.map((s) => s.name),
      'Westville',
      'Pinetown',
      'Umhlanga Rocks',
      'Hillcrest',
      'Glenwood',
      'Morningside',
      'Suncoast Casino',
      'Moses Mabhida Stadium',
    ];
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return all.take(6).toList();
    return all
        .where((p) => p.toLowerCase().contains(q))
        .take(8)
        .toList();
  }
}
