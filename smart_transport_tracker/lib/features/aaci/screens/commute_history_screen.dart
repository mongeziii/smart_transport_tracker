import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/common/common_widgets.dart';
import '../providers/aaci_providers.dart';
import '../widgets/commute_timeline_tile.dart';

/// Commute history + learned patterns screen.
/// Accessible from the 5th "Insights" tab in the bottom navigation.
class CommuteHistoryScreen extends ConsumerWidget {
  const CommuteHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(commuteHistoryProvider);
    final patterns = ref.watch(userCommutePatternProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Commute Insights'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(commuteHistoryProvider),
          ),
        ],
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StatePlaceholder(
          icon: Icons.error_outline,
          title: 'Could not load history',
          message: e.toString(),
        ),
        data: (sessions) {
          if (sessions.isEmpty && patterns.isEmpty) {
            return const StatePlaceholder(
              icon: Icons.directions_bus_outlined,
              title: 'No commutes yet',
              message:
                  'Complete a trip to start building your commute intelligence profile.',
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // ---- Learned patterns ----------------------------------------
              if (patterns.isNotEmpty) ...[
                const SectionHeader(title: 'Your commute patterns'),
                const SizedBox(height: 8),
                ...patterns.take(3).map(
                      (p) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: Container(
                            height: 44,
                            width: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                p.dayLabel,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            '${p.origin} → ${p.destination}',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${p.sessionCount} trips · avg delay '
                            '${p.averageDelayMinutes.toStringAsFixed(1)} min · '
                            '${p.timeLabel}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${(p.reliabilityScore * 100).toStringAsFixed(0)}%',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: p.isReliable
                                      ? AppColors.success
                                      : AppColors.warning,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'reliable',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 22),
              ],

              // ---- Privacy notice -------------------------------------------
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 16, color: AppColors.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Trip history is stored on your device and optionally '
                        'synced to your account. Clear it anytime in Settings.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ---- Recent trips --------------------------------------------
              if (sessions.isNotEmpty) ...[
                const SectionHeader(title: 'Recent trips'),
                const SizedBox(height: 8),
                ...sessions.take(20).map(
                      (s) => CommuteTimelineTile(session: s),
                    ),
              ],
            ],
          );
        },
      ),
    );
  }
}
