import 'package:equatable/equatable.dart';

class UserCommutePattern extends Equatable {
  const UserCommutePattern({
    required this.userId,
    required this.dayOfWeek,
    required this.typicalHour,
    required this.origin,
    required this.destination,
    required this.routeId,
    required this.sessionCount,
    required this.averageDelayMinutes,
    required this.reliabilityScore,
    required this.lastObservedAt,
  });

  final String userId;
  final int dayOfWeek; // 1 = Monday … 7 = Sunday
  final int typicalHour; // 0–23
  final String origin;
  final String destination;
  final String routeId;
  final int sessionCount;
  final double averageDelayMinutes;

  /// 0.0–1.0; 1.0 means always on time (delay <= 3 min).
  final double reliabilityScore;

  final DateTime lastObservedAt;

  String get dayLabel =>
      const ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][dayOfWeek];

  String get timeLabel {
    final hour = typicalHour % 12 == 0 ? 12 : typicalHour % 12;
    final period = typicalHour < 12 ? 'AM' : 'PM';
    return '$hour:00 $period';
  }

  bool get isReliable => reliabilityScore >= 0.7;

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'day_of_week': dayOfWeek,
        'typical_hour': typicalHour,
        'origin': origin,
        'destination': destination,
        'route_id': routeId,
        'session_count': sessionCount,
        'average_delay_minutes': averageDelayMinutes,
        'reliability_score': reliabilityScore,
        'last_observed_at': lastObservedAt.toIso8601String(),
      };

  factory UserCommutePattern.fromJson(Map<String, dynamic> json) =>
      UserCommutePattern(
        userId: json['user_id'].toString(),
        dayOfWeek: json['day_of_week'] as int,
        typicalHour: json['typical_hour'] as int,
        origin: json['origin'] as String,
        destination: json['destination'] as String,
        routeId: json['route_id'].toString(),
        sessionCount: json['session_count'] as int,
        averageDelayMinutes:
            (json['average_delay_minutes'] as num).toDouble(),
        reliabilityScore: (json['reliability_score'] as num).toDouble(),
        lastObservedAt:
            DateTime.parse(json['last_observed_at'].toString()),
      );

  @override
  List<Object?> get props =>
      [userId, dayOfWeek, typicalHour, origin, destination, routeId];
}
