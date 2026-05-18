import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

enum RecommendationType {
  alternateRoute,
  earlierDeparture,
  laterDeparture,
  disruptionWarning,
  lowDataMode,
  lowPowerMode,
  offlineCacheReady,
  habitInsight,
  generalSuggestion,
}

extension RecommendationTypeX on RecommendationType {
  IconData get icon => switch (this) {
        RecommendationType.alternateRoute => Icons.alt_route_rounded,
        RecommendationType.earlierDeparture => Icons.alarm_rounded,
        RecommendationType.laterDeparture => Icons.schedule_rounded,
        RecommendationType.disruptionWarning => Icons.warning_amber_rounded,
        RecommendationType.lowDataMode =>
          Icons.signal_cellular_alt_1_bar_rounded,
        RecommendationType.lowPowerMode => Icons.battery_saver_rounded,
        RecommendationType.offlineCacheReady => Icons.download_done_rounded,
        RecommendationType.habitInsight => Icons.insights_rounded,
        RecommendationType.generalSuggestion => Icons.lightbulb_rounded,
      };

  Color get color => switch (this) {
        RecommendationType.disruptionWarning => AppColors.danger,
        RecommendationType.alternateRoute => AppColors.warning,
        RecommendationType.earlierDeparture => AppColors.info,
        RecommendationType.laterDeparture => AppColors.info,
        RecommendationType.lowDataMode => AppColors.secondary,
        RecommendationType.lowPowerMode => AppColors.secondary,
        RecommendationType.offlineCacheReady => AppColors.success,
        RecommendationType.habitInsight => AppColors.primary,
        RecommendationType.generalSuggestion => AppColors.primary,
      };
}

class AACIRecommendation extends Equatable {
  const AACIRecommendation({
    required this.id,
    required this.type,
    required this.title,
    required this.explanation,
    required this.confidence,
    required this.generatedAt,
    this.actionLabel,
    this.actionRoute,
    this.estimatedDelayImpact,
    this.isUrgent = false,
    this.expiresAt,
  });

  final String id;
  final RecommendationType type;
  final String title;

  /// Human-readable explanation of WHY the recommendation is being made.
  final String explanation;

  /// Confidence score from 0.0 to 1.0.
  final double confidence;

  final DateTime generatedAt;

  /// Optional label for the CTA button (e.g. "See alternate routes").
  final String? actionLabel;

  /// GoRouter path to navigate to when the action is tapped.
  final String? actionRoute;

  /// Estimated delay impact in minutes (positive = delay, negative = time saved).
  final int? estimatedDelayImpact;

  final bool isUrgent;
  final DateTime? expiresAt;

  String get confidenceLabel => '${(confidence * 100).toStringAsFixed(0)}%';

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  @override
  List<Object?> get props =>
      [id, type, title, confidence, generatedAt, isUrgent];
}
