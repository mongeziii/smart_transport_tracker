import 'package:equatable/equatable.dart';

/// Lightweight representation of a transport route — used by the AI
/// engine to ground responses in real data.
class RouteData extends Equatable {
  const RouteData({
    required this.id,
    required this.name,
    required this.origin,
    required this.destination,
    required this.transportType,
    required this.baseFare,
    required this.distanceKm,
    required this.durationMin,
  });

  final String id;
  final String name;
  final String origin;
  final String destination;
  final String transportType;
  final double baseFare;
  final double distanceKm;
  final int durationMin;

  @override
  List<Object?> get props =>
      [id, name, origin, destination, transportType, baseFare, distanceKm, durationMin];
}

/// Lightweight representation of a transport stop.
class StopData extends Equatable {
  const StopData({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.description,
  });

  final String name;
  final double latitude;
  final double longitude;
  final String? description;

  @override
  List<Object?> get props => [name, latitude, longitude, description];
}

/// Snapshot of conditions used by the AI engine when answering.
class TransportContext extends Equatable {
  const TransportContext({
    this.routes = const [],
    this.stops = const [],
    this.weatherCondition,
    this.temperatureC,
    this.activeAlerts = 0,
    this.userName,
  });

  final List<RouteData> routes;
  final List<StopData> stops;
  final String? weatherCondition; // e.g. "Clear", "Rain"
  final double? temperatureC;
  final int activeAlerts;
  final String? userName;

  TransportContext copyWith({
    List<RouteData>? routes,
    List<StopData>? stops,
    String? weatherCondition,
    double? temperatureC,
    int? activeAlerts,
    String? userName,
  }) =>
      TransportContext(
        routes: routes ?? this.routes,
        stops: stops ?? this.stops,
        weatherCondition: weatherCondition ?? this.weatherCondition,
        temperatureC: temperatureC ?? this.temperatureC,
        activeAlerts: activeAlerts ?? this.activeAlerts,
        userName: userName ?? this.userName,
      );

  @override
  List<Object?> get props =>
      [routes, stops, weatherCondition, temperatureC, activeAlerts, userName];
}
