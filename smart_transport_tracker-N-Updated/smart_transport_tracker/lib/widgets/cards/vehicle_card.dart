import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/vehicle.dart';
import '../../theme/app_colors.dart';
import '../common/common_widgets.dart';

class VehicleCard extends StatelessWidget {
  const VehicleCard({
    super.key,
    required this.vehicle,
    this.distanceMeters,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.delayLabel,
    this.delayColor,
    this.showBookedBadge = false,
  });

  final Vehicle vehicle;
  final double? distanceMeters;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  /// Short AI delay hint, e.g. "+6 min".
  final String? delayLabel;
  final Color? delayColor;
  final bool showBookedBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? theme.colorScheme.primary : theme.dividerColor,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color:
                      theme.colorScheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  vehicle.transportType.icon,
                  color: theme.colorScheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            vehicle.routeName ??
                                vehicle.transportType.label,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (delayLabel != null && delayColor != null) ...[
                          const SizedBox(width: 6),
                          StatusBadge(
                            label: delayLabel!,
                            color: delayColor!,
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (showBookedBadge) ...[
                          const SizedBox(width: 6),
                          const StatusBadge(
                            label: 'Your ride',
                            color: AppColors.success,
                          ),
                        ],
                        const SizedBox(width: 8),
                        StatusBadge(
                          label: vehicle.status.label,
                          color: vehicle.status.color,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${vehicle.plateNumber} • ${vehicle.driverName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _Metric(
                          icon: Icons.speed_rounded,
                          label: '${vehicle.speed.toStringAsFixed(0)} km/h',
                        ),
                        const SizedBox(width: 12),
                        _Metric(
                          icon: Icons.event_seat_rounded,
                          label: vehicle.occupancy.label,
                          color: vehicle.occupancy.color,
                        ),
                        if (distanceMeters != null) ...[
                          const SizedBox(width: 12),
                          _Metric(
                            icon: Icons.place_rounded,
                            label: Formatters.distance(distanceMeters!),
                          ),
                        ],
                      ],
                    ),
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

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: c),
        ),
      ],
    );
  }
}
