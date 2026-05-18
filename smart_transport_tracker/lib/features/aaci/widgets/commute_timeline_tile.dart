import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../theme/app_colors.dart';
import '../models/commute_session.dart';

/// Single row in the commute history list.
/// Shows route, relative timestamp, and delay with colour coding:
/// green = early/on-time, amber = ≤5 min late, red = >5 min late.
class CommuteTimelineTile extends StatelessWidget {
  const CommuteTimelineTile({super.key, required this.session});

  final CommuteSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final delay = session.delayMinutes;

    final Color delayColor;
    final String delayLabel;
    if (delay == null) {
      delayColor = theme.colorScheme.onSurfaceVariant;
      delayLabel = 'In progress';
    } else if (delay <= 0) {
      delayColor = AppColors.success;
      delayLabel = delay == 0 ? 'On time' : '${-delay} min early';
    } else if (delay <= 5) {
      delayColor = AppColors.warning;
      delayLabel = '+$delay min';
    } else {
      delayColor = AppColors.danger;
      delayLabel = '+$delay min';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Route icon
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.directions_bus_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            // Route + time
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${session.origin} → ${session.destination}',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.relativeTime(session.startedAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Delay badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: delayColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                delayLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: delayColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
