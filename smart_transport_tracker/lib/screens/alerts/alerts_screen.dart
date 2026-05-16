import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../providers/data_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/alert_detail_bottom_sheet.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/sos_panic_ui.dart';

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final alerts = ref.watch(alertsProvider);
    final vehicles = ref.watch(vehiclesStreamProvider);
    final fleetCount =
        vehicles.maybeWhen(data: (v) => v.length, orElse: () => null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
        automaticallyImplyLeading: !embedded,
        actions: [
          const SosPanicToolbarChip(),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              ref.invalidate(alertsProvider);
              ref.invalidate(vehiclesStreamProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: alerts.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            SkeletonBlock(height: 72, radius: 20),
            SizedBox(height: 12),
            SkeletonBlock(height: 110, radius: 20),
            SizedBox(height: 12),
            SkeletonBlock(height: 110, radius: 20),
          ],
        ),
        error: (e, _) => StatePlaceholder(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load alerts',
          message: e.toString(),
          onRetry: () {
            ref.invalidate(alertsProvider);
            ref.invalidate(vehiclesStreamProvider);
          },
        ),
        data: (List<TransportAlert> list) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SosPanicBanner(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: vehicles.when(
                  loading: () => const LinearProgressIndicator(minHeight: 3),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (vList) => _LiveFleetStrip(count: vList.length),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(
                        child: StatePlaceholder(
                          icon: Icons.notifications_off_outlined,
                          title: 'No alerts',
                          message:
                              'You\'ll see service updates and disruptions here.',
                        ),
                      )
                    : RefreshIndicator(
                        color: theme.colorScheme.primary,
                        backgroundColor: theme.colorScheme.surface,
                        displacement: 40,
                        strokeWidth: 2.5,
                        onRefresh: () async {
                          ref.invalidate(alertsProvider);
                          ref.invalidate(vehiclesStreamProvider);
                          await Future.delayed(const Duration(milliseconds: 400));
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics()),
                          padding: const EdgeInsets.all(16),
                          itemCount: list.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final a = list[i];
                            final color = switch (a.severity) {
                              AlertSeverity.info => AppThemeColors.infoText,
                              AlertSeverity.warning => AppThemeColors.warningText,
                              AlertSeverity.danger => AppThemeColors.errorText,
                            };
                            final icon = switch (a.severity) {
                              AlertSeverity.info =>
                                Icons.info_outline_rounded,
                              AlertSeverity.warning =>
                                Icons.warning_amber_rounded,
                              AlertSeverity.danger =>
                                Icons.error_outline_rounded,
                            };
                            return _AlertCard(
                              alert: a,
                              theme: theme,
                              color: color,
                              icon: icon,
                              fleetCount: fleetCount,
                              onOpen: () =>
                                  showAlertDetailSheet(context, a),
                            )
                                .animate()
                                .fadeIn(
                                  delay: (45 * i).ms,
                                  duration: 380.ms,
                                  curve: Curves.easeOutCubic,
                                )
                                .slideY(
                                  begin: 0.05,
                                  end: 0,
                                  delay: (45 * i).ms,
                                  duration: 380.ms,
                                  curve: Curves.easeOutCubic,
                                );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveFleetStrip extends StatelessWidget {
  const _LiveFleetStrip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.directions_bus_filled_rounded,
                color: theme.colorScheme.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live fleet',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$count vehicles on map • stream updates',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.circle, color: AppColors.success, size: 10),
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.theme,
    required this.color,
    required this.icon,
    required this.fleetCount,
    required this.onOpen,
  });

  final TransportAlert alert;
  final ThemeData theme;
  final Color color;
  final IconData icon;
  final int? fleetCount;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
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
                          alert.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: alert.severity.name.toUpperCase(),
                        color: color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(alert.message),
                  if (fleetCount != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Fleet snapshot: $fleetCount vehicles reporting',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (alert.createdAt != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      Formatters.relativeTime(alert.createdAt!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
