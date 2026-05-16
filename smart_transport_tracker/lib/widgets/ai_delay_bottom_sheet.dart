import 'package:flutter/material.dart';

import '../models/delay_prediction.dart';

/// Full-screen-ish sheet with AI delay insight (used from Home and Route planner).
Future<void> showAiDelayInsightSheet(
  BuildContext context,
  DelayPrediction prediction,
) {
  final theme = Theme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(prediction.level.icon,
                        color: prediction.level.color, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        prediction.level.label,
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '+${prediction.delayMinutes} min · ${prediction.confidenceLabel} confidence',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  prediction.recommendation,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 20),
                Text(
                  'What we weigh',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (prediction.delayPercentage / 100).clamp(0, 1),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  valueColor:
                      AlwaysStoppedAnimation<Color>(prediction.level.color),
                ),
                if (prediction.factors.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: prediction.factors
                        .map(
                          (f) => Chip(
                            label: Text(f),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
