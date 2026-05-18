import 'package:equatable/equatable.dart';

class CommuteSession extends Equatable {
  const CommuteSession({
    required this.id,
    required this.userId,
    required this.startedAt,
    required this.origin,
    required this.destination,
    required this.routeId,
    this.endedAt,
    this.actualDurationMinutes,
    this.expectedDurationMinutes,
    this.delayMinutes,
    this.transportType,
    this.weatherCondition,
    this.occupancyAtDeparture,
    this.wasRecommendationFollowed,
    this.userRating,
    this.syncedToCloud = false,
  });

  final String id;
  final String userId;
  final DateTime startedAt;
  final String origin;
  final String destination;
  final String routeId;
  final DateTime? endedAt;
  final int? actualDurationMinutes;
  final int? expectedDurationMinutes;

  /// Positive = arrived late; negative = arrived early.
  final int? delayMinutes;

  final String? transportType;
  final String? weatherCondition;
  final String? occupancyAtDeparture;
  final bool? wasRecommendationFollowed;

  /// Optional 1–5 post-trip user rating.
  final int? userRating;

  final bool syncedToCloud;

  bool get isCompleted => endedAt != null;
  int get dayOfWeek => startedAt.weekday; // 1 = Monday … 7 = Sunday
  int get hourOfDay => startedAt.hour;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'started_at': startedAt.toIso8601String(),
        'origin': origin,
        'destination': destination,
        'route_id': routeId,
        'ended_at': endedAt?.toIso8601String(),
        'actual_duration_minutes': actualDurationMinutes,
        'expected_duration_minutes': expectedDurationMinutes,
        'delay_minutes': delayMinutes,
        'transport_type': transportType,
        'weather_condition': weatherCondition,
        'occupancy_at_departure': occupancyAtDeparture,
        'was_recommendation_followed': wasRecommendationFollowed,
        'user_rating': userRating,
      };

  factory CommuteSession.fromJson(Map<String, dynamic> json) => CommuteSession(
        id: json['id'].toString(),
        userId: json['user_id'].toString(),
        startedAt: DateTime.parse(json['started_at'].toString()),
        origin: json['origin'] as String? ?? '',
        destination: json['destination'] as String? ?? '',
        routeId: json['route_id']?.toString() ?? '',
        endedAt: json['ended_at'] != null
            ? DateTime.tryParse(json['ended_at'].toString())
            : null,
        actualDurationMinutes: json['actual_duration_minutes'] as int?,
        expectedDurationMinutes: json['expected_duration_minutes'] as int?,
        delayMinutes: json['delay_minutes'] as int?,
        transportType: json['transport_type'] as String?,
        weatherCondition: json['weather_condition'] as String?,
        occupancyAtDeparture: json['occupancy_at_departure'] as String?,
        wasRecommendationFollowed:
            json['was_recommendation_followed'] as bool?,
        userRating: json['user_rating'] as int?,
        syncedToCloud: true,
      );

  @override
  List<Object?> get props =>
      [id, userId, startedAt, origin, destination, routeId];
}
