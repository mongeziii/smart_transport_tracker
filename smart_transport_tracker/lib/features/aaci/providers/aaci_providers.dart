import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/app_providers.dart';
import '../../../providers/data_providers.dart';
import '../../../services/notification_service.dart';
import '../models/aaci_context.dart';
import '../models/aaci_recommendation.dart';
import '../models/adaptive_mode.dart';
import '../models/commute_session.dart';
import '../models/user_commute_pattern.dart';
import '../services/aaci_context_engine.dart';
import '../services/aaci_decision_engine.dart';
import '../services/adaptive_behavior_service.dart';
import '../services/commute_learning_service.dart';

// ---- 1. AACI Context Stream ------------------------------------------------

/// Streams [AACIContext] snapshots from [AACIContextEngine].
/// Passes the current vehicle list into the engine on each rebuild so
/// the occupancy + speed signals stay fresh.
final aaciContextProvider = StreamProvider<AACIContext>((ref) {
  final vehicles = ref.watch(vehiclesStreamProvider).valueOrNull ?? const [];
  AACIContextEngine.instance.start(vehiclesGetter: () => vehicles);
  ref.onDispose(AACIContextEngine.instance.stop);
  return AACIContextEngine.instance.contextStream;
});

// ---- 2. Adaptive Mode ------------------------------------------------------

class AdaptiveModeNotifier extends StateNotifier<AdaptiveMode> {
  AdaptiveModeNotifier() : super(AdaptiveBehaviorService.instance.restoreMode());

  Future<void> setMode(AdaptiveMode mode) async {
    if (state == mode) return;
    state = mode;
    await AdaptiveBehaviorService.instance.applyMode(mode);
  }
}

/// Current [AdaptiveMode]. Auto-updated whenever the AACI context changes.
/// Can also be set manually (e.g. from settings).
final adaptiveModeProvider =
    StateNotifierProvider<AdaptiveModeNotifier, AdaptiveMode>((ref) {
  final notifier = AdaptiveModeNotifier();

  // Watch context and drive mode changes automatically
  ref.listen<AsyncValue<AACIContext>>(aaciContextProvider, (_, next) {
    next.whenData((ctx) {
      final derived = AACIDecisionEngine.instance.deriveAdaptiveMode(ctx);
      notifier.setMode(derived);
    });
  });

  return notifier;
});

// ---- 3. Recommendations ----------------------------------------------------

// In-memory deduplication: only fire one notification per recommendation id.
// Resets on app restart — acceptable for MVP.
final _notifiedIds = <String>{};

/// Returns the current list of [AACIRecommendation]s, sorted by urgency
/// then confidence. Fires a proactive notification for the top urgent item
/// (deduplicated so it only fires once per recommendation).
final aaciRecommendationsProvider = Provider<List<AACIRecommendation>>((ref) {
  return ref.watch(aaciContextProvider).when(
    data: (ctx) {
      final recs = AACIDecisionEngine.instance.evaluate(ctx);

      // Fire proactive notification for the top urgent recommendation
      final urgent = recs.where((r) => r.isUrgent).firstOrNull;
      if (urgent != null && !_notifiedIds.contains(urgent.id)) {
        _notifiedIds.add(urgent.id);
        unawaited(NotificationService.instance.showAaciAlert(
          title: urgent.title,
          body: urgent.explanation,
        ));
      }

      return recs;
    },
    loading: () => const [],
    error: (_, __) => const [],
  );
});

// ---- 4. Commute History ----------------------------------------------------

/// All locally stored completed commute sessions, newest first.
final commuteHistoryProvider = FutureProvider<List<CommuteSession>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return CommuteLearningService.instance.getLocalSessions();
});

// ---- 5. Learned Patterns ---------------------------------------------------

/// Recurring commute patterns derived from the user's history.
/// Requires at least [AppConstants.aaciMinSessionsForPattern] trips per route.
final userCommutePatternProvider = Provider<List<UserCommutePattern>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return CommuteLearningService.instance.derivePatterns(user.id);
});
