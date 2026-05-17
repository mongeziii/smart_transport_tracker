import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum TransportType { taxi, minibus, bus, rapid }

extension TransportTypeX on TransportType {
  String get label => switch (this) {
        TransportType.taxi => 'Taxi',
        TransportType.minibus => 'Minibus',
        TransportType.bus => 'Bus',
        TransportType.rapid => 'Rapid Transit',
      };

  IconData get icon => switch (this) {
        TransportType.taxi => Icons.local_taxi_rounded,
        TransportType.minibus => Icons.airport_shuttle_rounded,
        TransportType.bus => Icons.directions_bus_rounded,
        TransportType.rapid => Icons.train_rounded,
      };

  String get apiValue => name;

  static TransportType fromString(String? value) {
    return TransportType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => TransportType.taxi,
    );
  }
}

enum Occupancy { low, medium, high }

extension OccupancyX on Occupancy {
  String get label => switch (this) {
        Occupancy.low => 'Plenty of seats',
        Occupancy.medium => 'Filling up',
        Occupancy.high => 'Almost full',
      };

  Color get color => switch (this) {
        Occupancy.low => AppColors.occLow,
        Occupancy.medium => AppColors.occMedium,
        Occupancy.high => AppColors.occHigh,
      };

  static Occupancy fromString(String? value) {
    return Occupancy.values.firstWhere(
      (o) => o.name == value,
      orElse: () => Occupancy.low,
    );
  }
}

enum VehicleStatus { active, idle, offline }

extension VehicleStatusX on VehicleStatus {
  String get label => switch (this) {
        VehicleStatus.active => 'On the move',
        VehicleStatus.idle => 'Idle',
        VehicleStatus.offline => 'Offline',
      };

  Color get color => switch (this) {
        VehicleStatus.active => AppColors.success,
        VehicleStatus.idle => AppColors.warning,
        VehicleStatus.offline => AppColors.danger,
      };

  static VehicleStatus fromString(String? value) {
    return VehicleStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => VehicleStatus.active,
    );
  }
}

class Vehicle extends Equatable {
  const Vehicle({
    required this.id,
    required this.plateNumber,
    required this.transportType,
    required this.driverName,
    required this.occupancy,
    required this.speed,
    required this.status,
    this.routeId,
    this.routeName,
    this.latitude = 0,
    this.longitude = 0,
    this.heading = 0,
    this.updatedAt,
    this.routeProgress,
  });

  final String id;
  final String plateNumber;
  final TransportType transportType;
  final String driverName;
  final Occupancy occupancy;
  final double speed; // km/h
  final VehicleStatus status;
  final String? routeId;
  final String? routeName;
  final double latitude;
  final double longitude;
  final double heading; // degrees
  final DateTime? updatedAt;
  /// Normalized progress along route polyline (0–1), from Supabase `route_progress`.
  final double? routeProgress;

  Vehicle copyWith({
    double? latitude,
    double? longitude,
    double? heading,
    double? speed,
    Occupancy? occupancy,
    VehicleStatus? status,
    DateTime? updatedAt,
    double? routeProgress,
  }) {
    return Vehicle(
      id: id,
      plateNumber: plateNumber,
      transportType: transportType,
      driverName: driverName,
      occupancy: occupancy ?? this.occupancy,
      speed: speed ?? this.speed,
      status: status ?? this.status,
      routeId: routeId,
      routeName: routeName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      heading: heading ?? this.heading,
      updatedAt: updatedAt ?? this.updatedAt,
      routeProgress: routeProgress ?? this.routeProgress,
    );
  }

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'].toString(),
      plateNumber: json['plate_number'] as String? ?? '',
      transportType: TransportTypeX.fromString(json['transport_type'] as String?),
      driverName: json['driver_name'] as String? ?? 'Unknown',
      occupancy: OccupancyX.fromString(json['occupancy'] as String?),
      speed: (json['speed'] as num?)?.toDouble() ?? 0,
      status: VehicleStatusX.fromString(json['status'] as String?),
      routeId: json['route_id']?.toString(),
      routeName: json['route_name'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      heading: (json['heading'] as num?)?.toDouble() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      routeProgress: (json['route_progress'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'plate_number': plateNumber,
        'transport_type': transportType.apiValue,
        'driver_name': driverName,
        'occupancy': occupancy.name,
        'speed': speed,
        'status': status.name,
        'route_id': routeId,
        'route_name': routeName,
        'latitude': latitude,
        'longitude': longitude,
        'heading': heading,
        'updated_at': updatedAt?.toIso8601String(),
        if (routeProgress != null) 'route_progress': routeProgress,
      };

  @override
  List<Object?> get props => [
        id,
        plateNumber,
        transportType,
        driverName,
        occupancy,
        speed,
        status,
        routeId,
        latitude,
        longitude,
        heading,
        updatedAt,
      ];
}
