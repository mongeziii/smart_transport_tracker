import 'package:uuid/uuid.dart';

import '../../../services/ai_prediction_service.dart';
import '../models/aaci_context.dart';
import '../models/aaci_recommendation.dart';
import '../models/adaptive_mode.dart';

/// Pure decision engine: given an [AACIContext], returns a prioritised
/// list of [AACIRecommendation]s.
///
/// No I/O — entirely deterministic. Calls the existing
/// [AIPredictionService] for the base delay prediction and augments
/// it with multi-signal contextual reasoning.
class AACIDecisionEngine {
  AACIDecisionEngine._();
  static final AACIDecisionEngine instance = AACIDecisionEngine._();

  final _uuid = const Uuid();

  /// Evaluate context and produce a sorted list of recommendations.
  /// Urgent recommendations come first; within each urgency tier
  /// recommendations are sorted by confidence descending.
  List<AACIRecommendation> evaluate(AACIContext context) {
    final recs = <AACIRecommendation>[];
    final now = DateTime.now();

    // ------------------------------------------------------------------ 1
    // Base delay prediction from the existing AI service
    final delay = AIPredictionService.instance.predictForRoute(
      routeId: 'aaci_current',
      vehiclesOnRoute: context.nearbyVehicles,
      weather: context.weather,
    );

    // ------------------------------------------------------------------ 2
    // Disruption warning
    if (delay.delayMinutes >= 10) {
      final weatherClause = context.isRainy
          ? ' and ${context.weather.condition.toLowerCase()} near ${context.weather.location}'
          : '';
      recs.add(AACIRecommendation(
        id: _uuid.v4(),
        type: RecommendationType.disruptionWarning,
        title: 'Disruption expected on your route',
        explanation:
            'High congestion$weatherClause may increase delays by approximately '
            '${delay.delayMinutes} minutes. [Confidence: ${delay.confidenceLabel}]',
        confidence: delay.confidence,
        generatedAt: now,
        actionLabel: 'See alternate routes',
        actionRoute: '/home/planner',
        estimatedDelayImpact: delay.delayMinutes,
        isUrgent: delay.delayMinutes >= 15,
        expiresAt: now.add(const Duration(minutes: 20)),
      ));
    }

    // ------------------------------------------------------------------ 3
    // Earlier departure (peak hour + bad history)
    if (context.isPeakHour && context.historicalDelayScore > 50) {
      recs.add(AACIRecommendation(
        id: _uuid.v4(),
        type: RecommendationType.earlierDeparture,
        title: 'Leave 10–15 min earlier today',
        explanation:
            'Your route typically sees elevated delays during this peak window '
            '(historical delay index: ${context.historicalDelayScore.toStringAsFixed(0)}/100). '
            'Departing earlier may help you avoid congestion.',
        confidence: 0.72,
        generatedAt: now,
        expiresAt: now.add(const Duration(hours: 1)),
      ));
    }

    // ------------------------------------------------------------------ 4
    // Battery saver mode
    if (context.isLowBattery &&
        context.currentMode != AdaptiveMode.lowPower) {
      recs.add(AACIRecommendation(
        id: _uuid.v4(),
        type: RecommendationType.lowPowerMode,
        title: 'Low battery — Battery Saver active',
        explanation:
            'Your battery is at ${context.batteryPercent}%. '
            'Refresh rates have been reduced and animations paused to '
            'extend battery life during your commute.',
        confidence: 1.0,
        generatedAt: now,
        isUrgent: true,
      ));
    }

    // ------------------------------------------------------------------ 5
    // Offline cache mode (no connection)
    if (context.hasNoConnection &&
        context.currentMode != AdaptiveMode.offline) {
      recs.add(AACIRecommendation(
        id: _uuid.v4(),
        type: RecommendationType.offlineCacheReady,
        title: 'No connection — using cached data',
        explanation:
            'Live transport data is unavailable. '
            'Your last known route and stop information has been loaded '
            'from the offline cache. Accuracy may be reduced.',
        confidence: 1.0,
        generatedAt: now,
        isUrgent: true,
      ));
    }

    // ------------------------------------------------------------------ 6
    // Low data mode (poor connection)
    if (context.hasPoorConnection &&
        context.currentMode == AdaptiveMode.normal) {
      recs.add(AACIRecommendation(
        id: _uuid.v4(),
        type: RecommendationType.lowDataMode,
        title: 'Weak signal — reducing data usage',
        explanation:
            'Network quality is low. Refresh intervals have been extended '
            'and background syncing paused to preserve your data allowance.',
        confidence: 0.9,
        generatedAt: now,
      ));
    }

    // ------------------------------------------------------------------ 7
    // Alternate route (high occupancy + delay)
    if (context.dominantOccupancy.index >= 2 && // Occupancy.high
        delay.delayMinutes >= 5) {
      recs.add(AACIRecommendation(
        id: _uuid.v4(),
        type: RecommendationType.alternateRoute,
        title: 'Vehicles on your route are packed',
        explanation:
            'Most nearby vehicles are at or near full capacity. '
            'An alternate route may offer a faster, more comfortable trip.',
        confidence: 0.68,
        generatedAt: now,
        actionLabel: 'Find alternatives',
        actionRoute: '/home/planner',
        expiresAt: now.add(const Duration(minutes: 30)),
      ));
    }

    // Sort: urgent first, then confidence descending
    recs.sort((a, b) {
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      return b.confidence.compareTo(a.confidence);
    });

    return recs.where((r) => !r.isExpired).toList();
  }

  /// Derives the appropriate [AdaptiveMode] from context signals.
  AdaptiveMode deriveAdaptiveMode(AACIContext context) {
    if (context.hasNoConnection) return AdaptiveMode.offline;
    if (context.isLowBattery) return AdaptiveMode.lowPower;
    if (context.hasPoorConnection) return AdaptiveMode.lowData;
    return AdaptiveMode.normal;
  }
}
