import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../providers/data_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/common_widgets.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final alerts = ref.watch(alertsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
        automaticallyImplyLeading: !embedded,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(alertsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: alerts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StatePlaceholder(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load alerts',
          message: e.toString(),
        ),
        data: (List<TransportAlert> list) {
          if (list.isEmpty) {
            return const Center(
              child: StatePlaceholder(
                icon: Icons.notifications_off_outlined,
                title: 'No alerts',
                message: 'You\'ll see service updates and disruptions here.',
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(alertsProvider);
              await Future.delayed(const Duration(milliseconds: 400));
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final a = list[i];
                final color = switch (a.severity) {
                  AlertSeverity.info => AppColors.info,
                  AlertSeverity.warning => AppColors.warning,
                  AlertSeverity.danger => AppColors.danger,
                };
                final icon = switch (a.severity) {
                  AlertSeverity.info => Icons.info_outline_rounded,
                  AlertSeverity.warning => Icons.warning_amber_rounded,
                  AlertSeverity.danger => Icons.error_outline_rounded,
                };
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 42,
                          width: 42,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      a.title,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  StatusBadge(
                                    label:
                                        a.severity.name.toUpperCase(),
                                    color: color,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(a.message),
                              if (a.createdAt != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  Formatters.relativeTime(a.createdAt!),
                                  style:
                                      theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
