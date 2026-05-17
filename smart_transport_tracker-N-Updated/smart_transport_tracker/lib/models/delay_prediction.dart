import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum DelayLevel { onTime, minor, moderate, severe }

extension DelayLevelX on DelayLevel {
  String get label => switch (this) {
        DelayLevel.onTime => 'On time',
        DelayLevel.minor => 'Slight delay',
        DelayLevel.moderate => 'Moderate delay',
        DelayLevel.severe => 'Heavy delay',
      };

  Color get color => switch (this) {
        DelayLevel.onTime => AppColors.success,
        DelayLevel.minor => AppColors.info,
        DelayLevel.moderate => AppColors.warning,
        DelayLevel.severe => AppColors.danger,
      };

  IconData get icon => switch (this) {
        DelayLevel.onTime => Icons.check_circle_rounded,
        DelayLevel.minor => Icons.timelapse_rounded,
        DelayLevel.moderate => Icons.warning_amber_rounded,
        DelayLevel.severe => Icons.error_rounded,
      };
}

class DelayPrediction extends Equatable {
  const DelayPrediction({
    required this.delayMinutes,
    required this.delayPercentage,
    required this.confidence,
    required this.level,
    required this.recommendation,
    required this.factors,
    required this.generatedAt,
  });

  final int delayMinutes;
  final double delayPercentage; // 0-100
  final double confidence; // 0-1
  final DelayLevel level;
  final String recommendation;
  final List<String> factors;
  final DateTime generatedAt;

  String get confidenceLabel => '${(confidence * 100).toStringAsFixed(0)}%';

  @override
  List<Object?> get props => [
        delayMinutes,
        delayPercentage,
        confidence,
        level,
        recommendation,
        factors,
        generatedAt,
      ];
}
