import 'dart:async';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/local_storage_service.dart';
import '../../../services/supabase_service.dart';
import '../models/commute_session.dart';
import '../models/user_commute_pattern.dart';

/// Stores and analyses completed commute sessions.
///
/// Uses Hive for offline persistence (device-local) and Supabase for
/// optional cloud sync. Pattern detection requires at least
/// [AppConstants.aaciMinSessionsForPattern] trips on the same route.
class CommuteLearningService {
  CommuteLearningService._();
  static final CommuteLearningService instance = CommuteLearningService._();

  // --- Session recording ----------------------------------------------------

  Future<void> startSession(CommuteSession session) async {
    await LocalStorageService.instance.write(
      AppConstants.boxAaciSessions,
      session.id,
      session.toJson(),
    );
    AppLogger.d('AACI: started session ${session.id}');
  }

  Future<void> endSession({
    required String sessionId,
    required DateTime endedAt,
    required int actualDurationMinutes,
    required int expectedDurationMinutes,
    String? weatherCondition,
    String? occupancyAtDeparture,
  }) async {
    final raw = LocalStorageService.instance.read<Map>(
      AppConstants.boxAaciSessions,
      sessionId,
    );
    if (raw == null) {
      AppLogger.w('AACI: endSession called for unknown id $sessionId');
      return;
    }
    final json = Map<String, dynamic>.from(raw);
    json['ended_at'] = endedAt.toIso8601String();
    json['actual_duration_minutes'] = actualDurationMinutes;
    json['expected_duration_minutes'] = expectedDurationMinutes;
    json['delay_minutes'] = actualDurationMinutes - expectedDurationMinutes;
    if (weatherCondition != null) json['weather_condition'] = weatherCondition;
    if (occupancyAtDeparture != null) {
      json['occupancy_at_departure'] = occupancyAtDeparture;
    }

    await LocalStorageService.instance.write(
      AppConstants.boxAaciSessions,
      sessionId,
      json,
    );
    AppLogger.d('AACI: ended session $sessionId, delay=${json['delay_minutes']}min');

    // Fire-and-forget cloud sync — never block the Hive write path
    unawaited(_syncToCloud(json));
  }

  // --- Retrieval ------------------------------------------------------------

  /// Returns all locally stored completed sessions, newest first.
  /// Capped at [AppConstants.aaciMaxStoredSessions] for performance.
  List<CommuteSession> getLocalSessions() {
    try {
      final box =
          LocalStorageService.instance.getBox(AppConstants.boxAaciSessions);
      final all = box.values
          .map((v) =>
              CommuteSession.fromJson(Map<String, dynamic>.from(v as Map)))
          .where((s) => s.isCompleted)
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

      return all.take(AppConstants.aaciMaxStoredSessions).toList();
    } catch (e, st) {
      AppLogger.e('CommuteLearningService.getLocalSessions error', e, st);
      return [];
    }
  }

  // --- Analytics ------------------------------------------------------------

  /// Returns a 0–100 delay score for a given day-of-week/hour combination.
  /// 0 = always on time; 100 = severe historical delays.
  double historicalDelayScoreFor({
    required int dayOfWeek,
    required int hour,
  }) {
    final sessions = getLocalSessions()
        .where((s) => s.dayOfWeek == dayOfWeek && s.hourOfDay == hour)
        .where((s) => s.delayMinutes != null)
        .toList();

    if (sessions.isEmpty) return 0.0;

    final avgDelay =
        sessions.map((s) => s.delayMinutes!.toDouble()).reduce((a, b) => a + b) /
            sessions.length;

    // 5 minutes average delay → 25 score; 20 minutes → 100 score
    return (avgDelay * 5).clamp(0.0, 100.0);
  }

  /// Derives recurring patterns from all completed sessions.
  /// Groups by (dayOfWeek, hour, origin, destination, routeId).
  List<UserCommutePattern> derivePatterns(String userId) {
    final sessions = getLocalSessions();
    if (sessions.isEmpty) return [];

    final groups = <String, List<CommuteSession>>{};
    for (final s in sessions) {
      final key =
          '${s.dayOfWeek}_${s.hourOfDay}_${s.origin}_${s.destination}_${s.routeId}';
      groups.putIfAbsent(key, () => []).add(s);
    }

    return groups.entries
        .where(
            (e) => e.value.length >= AppConstants.aaciMinSessionsForPattern)
        .map((e) {
          final list = e.value;
          final withDelay = list.where((s) => s.delayMinutes != null).toList();
          final avgDelay = withDelay.isEmpty
              ? 0.0
              : withDelay
                      .map((s) => s.delayMinutes!.toDouble())
                      .reduce((a, b) => a + b) /
                  withDelay.length;
          final onTimeCount =
              list.where((s) => (s.delayMinutes ?? 99) <= 3).length;
          final first = list.first;
          final lastSeen = list
              .map((s) => s.startedAt)
              .reduce((a, b) => a.isAfter(b) ? a : b);

          return UserCommutePattern(
            userId: userId,
            dayOfWeek: first.dayOfWeek,
            typicalHour: first.hourOfDay,
            origin: first.origin,
            destination: first.destination,
            routeId: first.routeId,
            sessionCount: list.length,
            averageDelayMinutes: avgDelay,
            reliabilityScore: onTimeCount / list.length,
            lastObservedAt: lastSeen,
          );
        })
        .toList()
      ..sort((a, b) => b.sessionCount.compareTo(a.sessionCount));
  }

  // --- Cloud sync -----------------------------------------------------------

  Future<void> _syncToCloud(Map<String, dynamic> sessionJson) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return;

    // Skip guest users — their data is local-only
    final userId = sessionJson['user_id']?.toString() ?? '';
    if (userId.startsWith('guest_')) return;

    try {
      await client.from('commute_sessions').upsert(sessionJson);
      AppLogger.d('AACI: synced session ${sessionJson['id']} to cloud');
    } catch (e) {
      AppLogger.w('AACI cloud sync failed: $e');
    }
  }
}
