import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/utils/external_maps.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../models/delay_prediction.dart';
import '../../models/vehicle.dart';
import '../../services/ai_prediction_service.dart';
import '../../theme/app_colors.dart';
import '../cards/vehicle_card.dart';

/// Full vehicle context sheet for map long-press / deep previews.
class VehicleMapDetailSheet extends StatelessWidget {
  const VehicleMapDetailSheet({
    super.key,
    required this.vehicle,
    required this.myLocation,
    this.delayPrediction,
    this.showBookedBadge = false,
  });

  final Vehicle vehicle;
  final LatLng myLocation;
  final DelayPrediction? delayPrediction;
  final bool showBookedBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distance = GeoUtils.haversineMeters(
      myLocation.latitude,
      myLocation.longitude,
      vehicle.latitude,
      vehicle.longitude,
    );
    final etaMinutes = ((distance / 1000) /
            (vehicle.speed.clamp(15, 70) / 60))
        .round()
        .clamp(1, 60);
    final delayRowPred = () {
      final p = delayPrediction;
      if (p == null ||
          !AIPredictionService.instance.vehicleShowsDelayRisk(vehicle, p)) {
        return null;
      }
      return p;
    }();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (delayRowPred != null) ...[
            Row(
              children: [
                Icon(delayRowPred.level.icon,
                    color: delayRowPred.level.color, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'AI: ${delayRowPred.level.label} · +${delayRowPred.delayMinutes} min fleet risk',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: delayRowPred.level.color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          VehicleCard(
            vehicle: vehicle,
            distanceMeters: distance,
            showBookedBadge: showBookedBadge,
            delayLabel: switch (delayRowPred) {
              null => null,
              final d => '+${d.delayMinutes}m',
            },
            delayColor: delayRowPred?.level.color,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ETA',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '$etaMinutes min',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: vehicle.occupancy.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Occupancy',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        vehicle.occupancy.label,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Distance',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        Formatters.distance(distance),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => showMapsDirectionsPicker(
              context,
              vehicle.latitude,
              vehicle.longitude,
            ),
            icon: const Icon(Icons.directions_rounded, size: 18),
            label: const Text('Directions'),
          ),
        ],
      ),
    );
  }
}

Future<void> showVehicleMapDetailSheet(
  BuildContext context, {
  required Vehicle vehicle,
  required LatLng myLocation,
  DelayPrediction? delayPrediction,
  bool showBookedBadge = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: VehicleMapDetailSheet(
            vehicle: vehicle,
            myLocation: myLocation,
            delayPrediction: delayPrediction,
            showBookedBadge: showBookedBadge,
          ),
        ),
      );
    },
  );
}
