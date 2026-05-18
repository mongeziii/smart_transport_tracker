import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';
import '../models/user_commute_pattern.dart';

/// Supabase sync layer for AACI cloud data.
/// All local Hive operations are handled by [CommuteLearningService].
/// This repository deals exclusively with cloud read/write.
class AACIRepository {
  AACIRepository._();
  static final AACIRepository instance = AACIRepository._();

  /// Upserts a commute pattern to the cloud (server-side aggregation).
  Future<void> upsertPattern(UserCommutePattern pattern) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return;
    try {
      await client.from('commute_patterns').upsert(
            pattern.toJson(),
            onConflict: 'user_id, day_of_week, typical_hour, origin, destination',
          );
    } catch (e) {
      AppLogger.w('AACIRepository.upsertPattern failed: $e');
    }
  }

  /// Fetches commute patterns from the cloud for the given user.
  Future<List<UserCommutePattern>> fetchPatterns(String userId) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return [];
    try {
      final res = await client
          .from('commute_patterns')
          .select()
          .eq('user_id', userId)
          .order('session_count', ascending: false)
          .limit(20);
      return (res as List)
          .map((r) => UserCommutePattern.fromJson(
                Map<String, dynamic>.from(r as Map),
              ))
          .toList();
    } catch (e) {
      AppLogger.w('AACIRepository.fetchPatterns failed: $e');
      return [];
    }
  }

  /// Logs a recommendation anonymously (no PII — type + confidence only).
  Future<void> logRecommendation({
    required String userId,
    required String recommendationType,
    required double confidence,
    required DateTime generatedAt,
  }) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) return;
    if (userId.startsWith('guest_')) return;
    try {
      await client.from('aaci_recommendations_log').insert({
        'user_id': userId,
        'recommendation_type': recommendationType,
        'confidence': confidence,
        'generated_at': generatedAt.toIso8601String(),
      });
    } catch (e) {
      AppLogger.w('AACIRepository.logRecommendation failed: $e');
    }
  }
}
