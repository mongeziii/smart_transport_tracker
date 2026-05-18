import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../theme/app_colors.dart';
import '../models/aaci_recommendation.dart';
import '../models/adaptive_mode.dart';
import '../providers/aaci_providers.dart';
import 'confidence_badge.dart';

/// Full-screen bottom sheet listing all active AACI recommendations.
/// Opened by tapping the [AACIInsightCard] on the home screen.
class RecommendationBottomSheet extends ConsumerWidget {
  const RecommendationBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recs = ref.watch(aaciRecommendationsProvider);
    final mode = ref.watch(adaptiveModeProvider);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          // Handle bar
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'AACI Insights',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                if (mode != AdaptiveMode.normal)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(mode.icon, size: 12, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          mode.label,
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          // List
          Expanded(
            child: recs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 48,
                          color: AppColors.success,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'All clear',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No active insights right now.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    itemCount: recs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) =>
                        _RecommendationTile(rec: recs[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  const _RecommendationTile({required this.rec});
  final AACIRecommendation rec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    color: rec.type.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      Icon(rec.type.icon, color: rec.type.color, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    rec.title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (rec.isUrgent)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      Icons.priority_high_rounded,
                      size: 16,
                      color: AppColors.danger,
                    ),
                  ),
                ConfidenceBadge(confidence: rec.confidence),
              ],
            ),
            const SizedBox(height: 8),
            Text(rec.explanation, style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              'Generated ${Formatters.relativeTime(rec.generatedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
            if (rec.actionLabel != null && rec.actionRoute != null) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.push(rec.actionRoute!);
                },
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: Text(rec.actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
