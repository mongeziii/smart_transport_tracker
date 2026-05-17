import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

class TransportStop extends Equatable {
  const TransportStop({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.routeIds = const [],
    this.address,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final List<String> routeIds;
  final String? address;

  LatLng get latLng => LatLng(latitude, longitude);

  factory TransportStop.fromJson(Map<String, dynamic> json) {
    return TransportStop(
      id: json['id'].toString(),
      name: json['stop_name'] as String? ?? json['name'] as String? ?? 'Stop',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      routeIds: ((json['route_ids'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'stop_name': name,
        'latitude': latitude,
        'longitude': longitude,
        'route_ids': routeIds,
        'address': address,
      };

  @override
  List<Object?> get props =>
      [id, name, latitude, longitude, routeIds, address];
}

class TransportRoute extends Equatable {
  const TransportRoute({
    required this.id,
    required this.name,
    required this.origin,
    required this.destination,
    this.transportType = 'taxi',
    this.distanceKm = 0,
    this.estimatedMinutes = 0,
    this.polyline = const [],
    this.fare,
  });

  final String id;
  final String name;
  final String origin;
  final String destination;
  final String transportType;
  final double distanceKm;
  final int estimatedMinutes;
  final List<LatLng> polyline;
  final double? fare;

  factory TransportRoute.fromJson(Map<String, dynamic> json) {
    final raw = (json['polyline'] as List?) ?? const [];
    final points = raw
        .map<LatLng?>((p) {
          if (p is Map) {
            final lat = (p['lat'] as num?)?.toDouble();
            final lng = (p['lng'] as num?)?.toDouble();
            if (lat == null || lng == null) return null;
            return LatLng(lat, lng);
          }
          return null;
        })
        .whereType<LatLng>()
        .toList();

    return TransportRoute(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      origin: json['origin'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      transportType: json['transport_type'] as String? ?? 'taxi',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 0,
      polyline: points,
      fare: (json['fare'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'origin': origin,
        'destination': destination,
        'transport_type': transportType,
        'distance_km': distanceKm,
        'estimated_minutes': estimatedMinutes,
        'polyline': polyline
            .map((p) => {'lat': p.latitude, 'lng': p.longitude})
            .toList(),
        'fare': fare,
      };

  @override
  List<Object?> get props =>
      [id, name, origin, destination, transportType, distanceKm];
}

/// A planned route returned by the routing service or the
/// haversine fallback. Multiple instances make up the alternatives
/// shown to the user.
class RoutePlan extends Equatable {
  const RoutePlan({
    required this.id,
    required this.summary,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
    required this.fare,
    this.transportType = 'taxi',
  });

  final String id;
  final String summary;
  final double distanceMeters;
  final int durationSeconds;
  final List<LatLng> points;
  final double fare;
  final String transportType;

  Duration get duration => Duration(seconds: durationSeconds);
  double get distanceKm => distanceMeters / 1000;

  @override
  List<Object?> get props =>
      [id, summary, distanceMeters, durationSeconds, fare, transportType];
}

enum AlertSeverity { info, warning, danger }

extension AlertSeverityX on AlertSeverity {
  static AlertSeverity fromString(String? v) =>
      AlertSeverity.values.firstWhere(
        (s) => s.name == v,
        orElse: () => AlertSeverity.info,
      );
}

class TransportAlert extends Equatable {
  const TransportAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.severity,
    this.routeId,
    this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final AlertSeverity severity;
  final String? routeId;
  final DateTime? createdAt;

  factory TransportAlert.fromJson(Map<String, dynamic> json) {
    return TransportAlert(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      severity: AlertSeverityX.fromString(json['severity'] as String?),
      routeId: json['route_id']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props =>
      [id, title, message, severity, routeId, createdAt];
}

enum TicketStatus { active, used, expired, cancelled }

extension TicketStatusX on TicketStatus {
  static TicketStatus fromString(String? v) => TicketStatus.values.firstWhere(
        (s) => s.name == v,
        orElse: () => TicketStatus.active,
      );

  String get label => switch (this) {
        TicketStatus.active => 'Active',
        TicketStatus.used => 'Used',
        TicketStatus.expired => 'Expired',
        TicketStatus.cancelled => 'Cancelled',
      };
}

class Ticket extends Equatable {
  const Ticket({
    required this.id,
    required this.userId,
    required this.routeName,
    required this.qrCode,
    required this.fare,
    required this.validUntil,
    required this.status,
    this.routeId,
    this.origin,
    this.destination,
    this.transportType = 'taxi',
    this.purchasedAt,
  });

  final String id;
  final String userId;
  final String? routeId;
  final String routeName;
  final String? origin;
  final String? destination;
  final String qrCode;
  final double fare;
  final DateTime validUntil;
  final TicketStatus status;
  final String transportType;
  final DateTime? purchasedAt;

  bool get isValid =>
      status == TicketStatus.active && validUntil.isAfter(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'route_id': routeId,
        'route_name': routeName,
        'origin': origin,
        'destination': destination,
        'qr_code': qrCode,
        'fare': fare,
        'valid_until': validUntil.toIso8601String(),
        'status': status.name,
        'transport_type': transportType,
        'purchased_at': purchasedAt?.toIso8601String(),
      };

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'].toString(),
      userId: json['user_id'].toString(),
      routeId: json['route_id']?.toString(),
      routeName: json['route_name'] as String? ?? '',
      origin: json['origin'] as String?,
      destination: json['destination'] as String?,
      qrCode: json['qr_code'] as String? ?? '',
      fare: (json['fare'] as num?)?.toDouble() ?? 0,
      validUntil: DateTime.tryParse(json['valid_until'].toString()) ??
          DateTime.now().add(const Duration(hours: 4)),
      status: TicketStatusX.fromString(json['status'] as String?),
      transportType: json['transport_type'] as String? ?? 'taxi',
      purchasedAt: json['purchased_at'] != null
          ? DateTime.tryParse(json['purchased_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props =>
      [id, userId, routeName, qrCode, fare, validUntil, status];
}

class FavoriteRoute extends Equatable {
  const FavoriteRoute({
    required this.id,
    required this.userId,
    required this.origin,
    required this.destination,
    this.label,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String origin;
  final String destination;
  final String? label;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'origin': origin,
        'destination': destination,
        'label': label,
        'created_at': createdAt?.toIso8601String(),
      };

  factory FavoriteRoute.fromJson(Map<String, dynamic> json) {
    return FavoriteRoute(
      id: json['id'].toString(),
      userId: json['user_id'].toString(),
      origin: json['origin'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      label: json['label'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props =>
      [id, userId, origin, destination, label, createdAt];
}

class Rating extends Equatable {
  const Rating({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.overall,
    required this.punctuality,
    required this.cleanliness,
    required this.safety,
    this.driverBehavior,
    this.reviewText,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String vehicleId;
  final double overall;
  final double punctuality;
  final double cleanliness;
  final double safety;
  final double? driverBehavior;
  final String? reviewText;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'vehicle_id': vehicleId,
        'overall_rating': overall,
        'punctuality_rating': punctuality,
        'cleanliness_rating': cleanliness,
        'safety_rating': safety,
        'driver_behavior_rating': driverBehavior,
        'review_text': reviewText,
        'created_at': createdAt?.toIso8601String(),
      };

  @override
  List<Object?> get props => [
        id,
        userId,
        vehicleId,
        overall,
        punctuality,
        cleanliness,
        safety,
        driverBehavior,
      ];
}

class Weather extends Equatable {
  const Weather({
    required this.temperature,
    required this.condition,
    required this.description,
    required this.humidity,
    required this.windSpeed,
    required this.icon,
    required this.location,
  });

  final double temperature;
  final String condition;
  final String description;
  final int humidity;
  final double windSpeed;
  final String icon;
  final String location;

  factory Weather.demo() => const Weather(
        temperature: 24,
        condition: 'Clear',
        description: 'Mostly sunny',
        humidity: 62,
        windSpeed: 4.5,
        icon: '01d',
        location: 'Durban',
      );

  factory Weather.fromOpenWeather(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>? ?? {};
    final weather = (json['weather'] as List?)?.first as Map<String, dynamic>?;
    final wind = json['wind'] as Map<String, dynamic>? ?? {};
    return Weather(
      temperature: (main['temp'] as num?)?.toDouble() ?? 0,
      condition: weather?['main'] as String? ?? 'Clear',
      description: weather?['description'] as String? ?? '',
      humidity: (main['humidity'] as num?)?.toInt() ?? 0,
      windSpeed: (wind['speed'] as num?)?.toDouble() ?? 0,
      icon: weather?['icon'] as String? ?? '01d',
      location: json['name'] as String? ?? 'Unknown',
    );
  }

  @override
  List<Object?> get props =>
      [temperature, condition, description, humidity, windSpeed, icon, location];
}
