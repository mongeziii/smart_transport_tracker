import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/vehicle.dart';
import '../../providers/data_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/common_widgets.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final vehiclesAsync = ref.watch(vehiclesStreamProvider);
    final routesAsync = ref.watch(routesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Operator dashboard')),
      body: vehiclesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StatePlaceholder(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load fleet',
          message: e.toString(),
        ),
        data: (vehicles) {
          final active =
              vehicles.where((v) => v.status == VehicleStatus.active).length;
          final idle =
              vehicles.where((v) => v.status == VehicleStatus.idle).length;
          final crowded = vehicles
              .where((v) => v.occupancy == Occupancy.high)
              .length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Active',
                      value: '$active',
                      color: AppColors.success,
                      icon: Icons.directions_bus_filled_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Idle',
                      value: '$idle',
                      color: AppColors.warning,
                      icon: Icons.pause_circle_outline_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Crowded',
                      value: '$crowded',
                      color: AppColors.danger,
                      icon: Icons.groups_2_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SectionHeader(title: 'Hourly ridership (today)'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  child: SizedBox(
                    height: 220,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          topTitles: const AxisTitles(),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 26,
                              getTitlesWidget: (value, _) {
                                final hour = value.toInt() + 6;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    '${hour}h',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(12, (i) {
                          // Synthetic but plausible hourly distribution
                          final base = [
                            12, 28, 60, 75, 50, 38,
                            45, 55, 80, 92, 70, 40
                          ][i].toDouble();
                          final isPeak = i == 2 || i == 9;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: base,
                                width: 14,
                                borderRadius:
                                    BorderRadius.circular(6),
                                color: isPeak
                                    ? AppColors.primary
                                    : AppColors.primary
                                        .withValues(alpha: 0.55),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Routes'),
              const SizedBox(height: 8),
              routesAsync.when(
                loading: () =>
                    const SkeletonBlock(height: 140, radius: 16),
                error: (_, __) => const SizedBox.shrink(),
                data: (routes) => Column(
                  children: routes
                      .map(
                        (r) => Card(
                          child: ListTile(
                            leading: Container(
                              height: 38,
                              width: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primary
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.alt_route_rounded,
                                  color: AppColors.primary),
                            ),
                            title: Text(r.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              '${r.origin} → ${r.destination} • ${r.transportType.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(
                              'R${r.fare?.toStringAsFixed(0) ?? '0'}',
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
