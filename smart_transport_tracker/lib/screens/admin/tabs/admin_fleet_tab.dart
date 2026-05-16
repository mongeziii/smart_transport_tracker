import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';

import '../../../config/env_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/vehicle.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/data_providers.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common/common_widgets.dart';
import '../../../widgets/maps/smart_transport_tile_layer.dart';

class AdminFleetTab extends ConsumerStatefulWidget {
  const AdminFleetTab({super.key});

  @override
  ConsumerState<AdminFleetTab> createState() => _AdminFleetTabState();
}

class _AdminFleetTabState extends ConsumerState<AdminFleetTab>
    with AutomaticKeepAliveClientMixin {
  final MapController _map = MapController();

  @override
  bool get wantKeepAlive => true;

  LatLng _center(List<Vehicle> vehicles) {
    final active = vehicles.where((v) => v.latitude.abs() > 0.001).toList();
    if (active.isEmpty) {
      return LatLng(EnvConfig.defaultLat, EnvConfig.defaultLng);
    }
    final lat =
        active.map((v) => v.latitude).reduce((a, b) => a + b) / active.length;
    final lng = active.map((v) => v.longitude).reduce((a, b) => a + b) /
        active.length;
    return LatLng(lat, lng);
  }

  Future<void> _exportFleetCsv(List<Vehicle> vehicles) async {
    const converter = ListToCsvConverter();
    final rows = <List<dynamic>>[
      [
        'id',
        'plate',
        'driver',
        'route',
        'transport_type',
        'status',
        'occupancy',
        'speed_kmh',
      ],
      for (final v in vehicles)
        [
          v.id,
          v.plateNumber,
          v.driverName,
          v.routeName ?? '',
          v.transportType.apiValue,
          v.status.name,
          v.occupancy.name,
          v.speed,
        ],
    ];
    await Share.share(
      converter.convert(rows),
      subject: 'Smart Transport fleet export',
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final fleetAsync = ref.watch(adminFleetProvider);
    final streamFallback = ref.watch(vehiclesStreamProvider);

    return fleetAsync.when(
      loading: () => streamFallback.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StatePlaceholder(
          icon: Icons.map_outlined,
          title: 'Fleet unavailable',
          message: e.toString(),
          onRetry: () {
            ref.invalidate(adminFleetProvider);
            ref.invalidate(vehiclesStreamProvider);
          },
        ),
        data: (v) => _FleetBody(
          vehicles: v,
          mapController: _map,
          center: _center(v),
          onExport: () => _exportFleetCsv(v),
          onRefresh: () {
            ref.invalidate(adminFleetProvider);
            ref.invalidate(vehiclesStreamProvider);
          },
        ),
      ),
      error: (_, __) => streamFallback.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StatePlaceholder(
          icon: Icons.map_outlined,
          title: 'Fleet unavailable',
          message: e.toString(),
          onRetry: () => ref.invalidate(adminFleetProvider),
        ),
        data: (v) => _FleetBody(
          vehicles: v,
          mapController: _map,
          center: _center(v),
          onExport: () => _exportFleetCsv(v),
          onRefresh: () => ref.invalidate(vehiclesStreamProvider),
        ),
      ),
      data: (vehicles) => _FleetBody(
        vehicles: vehicles,
        mapController: _map,
        center: _center(vehicles),
        onExport: () => _exportFleetCsv(vehicles),
        onRefresh: () => ref.invalidate(adminFleetProvider),
      ),
    );
  }
}

class _FleetBody extends StatelessWidget {
  const _FleetBody({
    required this.vehicles,
    required this.mapController,
    required this.center,
    required this.onExport,
    required this.onRefresh,
  });

  final List<Vehicle> vehicles;
  final MapController mapController;
  final LatLng center;
  final VoidCallback onExport;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                'Fleet (${vehicles.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppThemeColors.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh',
                onPressed: onRefresh,
                icon: const Icon(Icons.sync_rounded),
              ),
              OutlinedButton.icon(
                onPressed: vehicles.isEmpty ? null : onExport,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Export CSV'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppThemeColors.navyPrimary,
                  side: const BorderSide(color: AppThemeColors.borderLight),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 5,
          child: vehicles.isEmpty
              ? const Center(child: Text('No vehicles in fleet.'))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: vehicles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _VehicleCard(vehicle: vehicles[i]),
                ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: AppConstants.defaultZoom - 0.5,
                ),
                children: [
                  const SmartTransportTileLayer(
                    userAgentPackageName: 'smart_transport_tracker',
                  ),
                  MarkerLayer(
                    markers: [
                      for (final v in vehicles)
                        if (v.latitude.abs() > 0.001)
                          Marker(
                            point: LatLng(v.latitude, v.longitude),
                            width: 40,
                            height: 40,
                            child: Icon(
                              v.transportType.icon,
                              color: v.status == VehicleStatus.active
                                  ? AppThemeColors.successText
                                  : v.status == VehicleStatus.idle
                                      ? AppThemeColors.warningText
                                      : AppThemeColors.errorText,
                            ),
                          ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(AppConstants.mapAttribution),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (vehicle.status) {
      VehicleStatus.active => (
          AppThemeColors.successBg,
          AppThemeColors.successText,
        ),
      VehicleStatus.idle => (
          AppThemeColors.warningBg,
          AppThemeColors.warningText,
        ),
      VehicleStatus.offline => (
          AppThemeColors.errorBg,
          AppThemeColors.errorText,
        ),
    };
    final occColor = vehicle.occupancy.color;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppThemeColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.borderLight, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(
              Icons.directions_bus_filled_rounded,
              color: fg,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.plateNumber,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppThemeColors.textPrimary,
                  ),
                ),
                Text(
                  '${vehicle.driverName} · ${vehicle.routeName ?? 'No route'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppThemeColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: occColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  vehicle.occupancy.label.split(' ').first,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: occColor,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${vehicle.speed.toStringAsFixed(0)} km/h',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppThemeColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
