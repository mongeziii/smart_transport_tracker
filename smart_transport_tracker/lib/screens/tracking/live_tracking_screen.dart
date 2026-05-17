import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../models/vehicle.dart';
import '../../providers/data_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/cards/vehicle_card.dart';
import '../../widgets/common/common_widgets.dart';

class LiveTrackingScreen extends ConsumerStatefulWidget {
  const LiveTrackingScreen({super.key, this.embedded = false});

  /// When `true`, renders without a top app-bar so the map fills
  /// the bottom-nav shell.
  final bool embedded;

  @override
  ConsumerState<LiveTrackingScreen> createState() =>
      _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen> {
  final MapController _map = MapController();
  Vehicle? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stream = ref.watch(vehiclesStreamProvider);
    final loc = ref.watch(currentLocationProvider);

    final center = loc.maybeWhen(
      data: (l) => l,
      orElse: () =>
          const LatLng(AppConstants.defaultLatitude, AppConstants.defaultLongitude),
    );

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Live tracking'),
              actions: [
                IconButton(
                  onPressed: () => ref.invalidate(vehiclesStreamProvider),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
      body: SafeArea(
        top: !widget.embedded,
        child: Stack(
          children: [
            stream.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => StatePlaceholder(
                icon: Icons.cloud_off_rounded,
                title: 'Realtime stream unavailable',
                message: e.toString(),
              ),
              data: (vehicles) => FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: AppConstants.defaultZoom,
                  minZoom: 4,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: AppConstants.mapTileUrl,
                    userAgentPackageName: 'com.example.smart_transport',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 30,
                        height: 30,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary
                                    .withValues(alpha: 0.4),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                      ...vehicles.map((v) => Marker(
                            point: LatLng(v.latitude, v.longitude),
                            width: 50,
                            height: 50,
                            child: GestureDetector(
                              onTap: () => setState(() => _selected = v),
                              child: _VehicleMarker(vehicle: v),
                            ),
                          )),
                    ],
                  ),
                  RichAttributionWidget(
                    attributions: const [
                      TextSourceAttribution(AppConstants.mapAttribution),
                    ],
                  ),
                ],
              ),
            ),

            // Header overlay
            if (widget.embedded)
              Positioned(
                top: 8,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.circle,
                              color: AppColors.success, size: 10),
                          const SizedBox(width: 8),
                          Text(
                            'Live',
                            style: theme.textTheme.labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Recenter FAB
            Positioned(
              bottom: _selected != null ? 220 : 24,
              right: 16,
              child: FloatingActionButton.small(
                heroTag: 'recenter',
                onPressed: () => _map.move(center, AppConstants.defaultZoom),
                child: const Icon(Icons.my_location_rounded),
              ),
            ),

            // Selected vehicle bottom sheet
            if (_selected != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: _VehicleDetailsSheet(
                  vehicle: _selected!,
                  myLocation: center,
                  onClose: () => setState(() => _selected = null),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VehicleMarker extends StatelessWidget {
  const _VehicleMarker({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      builder: (_, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: vehicle.status.color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 6),
              ],
            ),
            child: Icon(
              vehicle.transportType.icon,
              color: Colors.white,
              size: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleDetailsSheet extends StatelessWidget {
  const _VehicleDetailsSheet({
    required this.vehicle,
    required this.myLocation,
    required this.onClose,
  });

  final Vehicle vehicle;
  final LatLng myLocation;
  final VoidCallback onClose;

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

    return Material(
      borderRadius: BorderRadius.circular(22),
      color: theme.cardColor,
      elevation: 12,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            VehicleCard(
              vehicle: vehicle,
              distanceMeters: distance,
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
                        Text('ETA',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            )),
                        Text('$etaMinutes min',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: vehicle.occupancy.color
                          .withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Occupancy',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            )),
                        Text(vehicle.occupancy.label,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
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
                        Text('Distance',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            )),
                        Text(Formatters.distance(distance),
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
