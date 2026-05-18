import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../theme/app_colors.dart';
import '../models/aaci_recommendation.dart';
import '../models/adaptive_mode.dart';
import '../providers/aaci_providers.dart';
import 'confidence_badge.dart';
import 'recommendation_bottom_sheet.dart';

/// Home screen card showing the top AACI recommendation.
/// Tapping opens [RecommendationBottomSheet] with the full list.
/// Hidden when no recommendations are active.
class AACIInsightCard extends ConsumerWidget {
  const AACIInsightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Optimised select: only rebuilds when the top recommendation changes
    final topRec = ref.watch(
      aaciRecommendationsProvider.select((recs) => recs.firstOrNull),
    );
    final allRecs = ref.watch(aaciRecommendationsProvider);
    final mode = ref.watch(adaptiveModeProvider);

    if (topRec == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final suppressAnims = mode.suppressAnimations;

    Widget card = Card(
      child: InkWell(
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: theme.colorScheme.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (_) => const RecommendationBottomSheet(),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 36,
                    width: 36,
                    decoration: BoxDecoration(
                      color: topRec.type.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(topRec.type.icon,
                        color: topRec.type.color, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AACI Insight',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          topRec.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ConfidenceBadge(confidence: topRec.confidence),
                ],
              ),
              const SizedBox(height: 10),
              Text(topRec.explanation, style: theme.textTheme.bodyMedium),
              if (allRecs.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '+${allRecs.length - 1} more insight${allRecs.length > 2 ? 's' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Tap to view all',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              if (topRec.actionLabel != null &&
                  topRec.actionRoute != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: () => context.push(topRec.actionRoute!),
                    child: Text(topRec.actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (suppressAnims) return card;

    // Animate entrance; shimmer pulse on urgent recommendations
    card = card
        .animate()
        .fadeIn(duration: 350.ms)
        .slideY(begin: 0.04, end: 0);

    if (topRec.isUrgent) {
      card = card
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .shimmer(
            duration: 1200.ms,
            color: topRec.type.color.withValues(alpha: 0.15),
          );
    }

    return card;
  }
}
