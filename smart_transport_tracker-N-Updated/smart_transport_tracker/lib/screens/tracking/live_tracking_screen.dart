import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/favorite_route_map.dart';
import '../../core/utils/geo_utils.dart';
import '../../models/delay_prediction.dart';
import '../../models/transport_models.dart';
import '../../models/vehicle.dart';
import '../../maps/map_tile_preload_service.dart';
import '../../maps/vehicle_position_lerp.dart';
import '../../providers/connectivity_providers.dart';
import '../../providers/data_providers.dart';
import '../../providers/emergency_providers.dart';
import '../../providers/voice_intent_providers.dart';
import '../../services/ai_prediction_service.dart';
import '../../services/emergency_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cards/vehicle_card.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/maps/smart_transport_tile_layer.dart';
import '../../widgets/maps/vehicle_map_detail_sheet.dart';
import '../../widgets/sos_button.dart';
import '../../widgets/offline_ribbon.dart';
import '../../widgets/sos_panic_ui.dart';
import '../../widgets/vehicle_preview_sheet.dart';

LatLng _alertAnchorOnMap(
  TransportAlert alert,
  List<TransportRoute> routes,
  List<Vehicle> vehicles,
  LatLng mapCenter,
) {
  final rid = alert.routeId?.trim();
  if (rid != null && rid.isNotEmpty) {
    for (final r in routes) {
      if (r.id == rid && r.polyline.isNotEmpty) {
        final mid = r.polyline.length ~/ 2;
        return r.polyline[mid];
      }
    }
    for (final v in vehicles) {
      if (v.routeId == rid) {
        return LatLng(v.latitude, v.longitude);
      }
    }
  }
  return mapCenter;
}

IconData _alertSeverityIcon(AlertSeverity s) => switch (s) {
      AlertSeverity.danger => Icons.priority_high_rounded,
      AlertSeverity.warning => Icons.report_problem_rounded,
      AlertSeverity.info => Icons.info_rounded,
    };

List<Polyline> _dangerCorridorPolylines(
  List<TransportRoute> routes,
  List<TransportAlert> alerts,
) {
  final dangerIds = alerts
      .where((a) =>
          a.severity == AlertSeverity.danger &&
          (a.routeId?.trim().isNotEmpty ?? false))
      .map((a) => a.routeId!.trim())
      .toSet();
  final out = <Polyline>[];
  for (final r in routes) {
    if (!dangerIds.contains(r.id) || r.polyline.length < 2) continue;
    out.add(
      Polyline(
        points: r.polyline,
        color: const Color(0xFFFF9800).withValues(alpha: 0.38),
        strokeWidth: 12,
        borderStrokeWidth: 1.2,
        borderColor: const Color(0xFF0F172A).withValues(alpha: 0.35),
      ),
    );
  }
  return out;
}

Color? _weatherMapTint(Weather? weather) {
  if (weather == null) return null;
  final c = weather.condition.toLowerCase();
  if (c.contains('rain') || weather.rainMm > 0.5) {
    return const Color(0xFF1565C0).withValues(alpha: 0.09);
  }
  if (c.contains('thunder') || c.contains('storm')) {
    return const Color(0xFF4A148C).withValues(alpha: 0.08);
  }
  if (c.contains('cloud')) {
    return const Color(0xFF455A64).withValues(alpha: 0.06);
  }
  if (c.contains('clear') || c.contains('sun')) {
    return const Color(0xFFFFA000).withValues(alpha: 0.05);
  }
  return const Color(0xFF0D47A1).withValues(alpha: 0.04);
}

class LiveTrackingScreen extends ConsumerStatefulWidget {
  const LiveTrackingScreen({super.key, this.embedded = false});

  /// When `true`, renders without a top app-bar so the map fills
  /// the bottom-nav shell.
  final bool embedded;

  @override
  ConsumerState<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen>
    with TickerProviderStateMixin {
  final MapController _map = MapController();
  bool _hasCentered = false;
  AnimationController? _camMoveCtrl;
  CurvedAnimation? _camCurve;
  final VehiclePositionLerper _vehicleLerper = VehiclePositionLerper();
  Ticker? _vehicleMotionTicker;
  bool _didPreloadTiles = false;

  @override
  void initState() {
    super.initState();
    _camMoveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _vehicleMotionTicker = createTicker((elapsed) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (_vehicleLerper.needsTickAt(now) && mounted) {
        setState(() {});
      }
    });
    _vehicleMotionTicker!.start();
  }

  @override
  void dispose() {
    _vehicleMotionTicker?.dispose();
    _camCurve?.dispose();
    _camMoveCtrl?.dispose();
    super.dispose();
  }

  void _runCameraAnimation(LatLng dest, double zoom) {
    final ctrl = _camMoveCtrl;
    if (ctrl == null || !mounted) return;
    _camCurve?.dispose();
    _camCurve = null;
    ctrl.stop();

    late final LatLng from;
    late final double fromZ;
    try {
      from = _map.camera.center;
      fromZ = _map.camera.zoom;
    } catch (_) {
      _map.move(dest, zoom);
      return;
    }

    final curve = CurvedAnimation(parent: ctrl, curve: Curves.easeOutCubic);
    _camCurve = curve;
    void tick() {
      if (!mounted) return;
      final t = curve.value;
      final lat = from.latitude + (dest.latitude - from.latitude) * t;
      final lng = from.longitude + (dest.longitude - from.longitude) * t;
      final z = fromZ + (zoom - fromZ) * t;
      _map.move(LatLng(lat, lng), z);
    }

    curve.addListener(tick);
    ctrl.reset();
    ctrl.forward().whenComplete(() {
      curve.removeListener(tick);
      if (_camCurve == curve) {
        curve.dispose();
        _camCurve = null;
      }
    });
  }

  Vehicle? _vehicleById(List<Vehicle> vehicles, String? id) {
    if (id == null) return null;
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  List<Polyline> _favoritePolylines(
    List<FavoriteRoute> favs,
    String? selectedId,
  ) {
    final out = <Polyline>[];
    for (final f in favs) {
      final pts = FavoriteRouteMap.polylineForFavorite(f);
      if (pts.length < 2) continue;
      final selected = f.id == selectedId;
      out.add(
        Polyline(
          points: pts,
          color: AppColors.tertiary.withValues(alpha: selected ? 0.95 : 0.45),
          strokeWidth: selected ? 5.5 : 3,
          borderStrokeWidth: selected ? 2 : 1.2,
          borderColor: const Color(0xFF0F172A).withValues(alpha: 0.55),
        ),
      );
    }
    return out;
  }

  Polyline? _selectedVehicleRoutePolyline(
    Vehicle? v,
    List<TransportRoute> routes,
  ) {
    if (v?.routeId == null) return null;
    for (final r in routes) {
      if (r.id == v!.routeId && r.polyline.length >= 2) {
        return Polyline(
          points: r.polyline,
          color: AppColors.secondary,
          strokeWidth: 5,
          borderStrokeWidth: 2,
          borderColor: const Color(0xFF0F172A).withValues(alpha: 0.65),
        );
      }
    }
    return null;
  }

  String _etaHint(Vehicle v, LatLng from) {
    final distance = GeoUtils.haversineMeters(
      from.latitude,
      from.longitude,
      v.latitude,
      v.longitude,
    );
    final eta = ((distance / 1000) / (v.speed.clamp(15, 70) / 60))
        .round()
        .clamp(1, 99);
    return '${eta}m';
  }

  void _openMapLegend() {
    final t = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Text(
                'Map legend',
                style: t.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const ListTile(
                leading: Icon(Icons.near_me, color: AppThemeColors.navyPrimary),
                title: Text('Your position'),
                subtitle: Text(
                  'Blue dot and ring when GPS is available.',
                ),
              ),
              const ListTile(
                leading: Icon(Icons.directions_bus_filled_rounded),
                title: Text('Vehicles'),
                subtitle: Text(
                  'Markers show type, delay hints when AI risk is elevated, and “booked” when you hold a ticket on that route.',
                ),
              ),
              const ListTile(
                leading: Icon(Icons.star_rounded, color: AppColors.tertiary),
                title: Text('Favorite routes'),
                subtitle: Text('Star anchors from saved routes; tap to focus the map.'),
              ),
              const ListTile(
                leading: Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                title: Text('Transit alerts'),
                subtitle: Text('Icons mark incident or advisory points.'),
              ),
              const ListTile(
                leading: Icon(Icons.layers_outlined, color: AppColors.secondary),
                title: Text('Caution corridor'),
                subtitle: Text(
                  'Wide amber line along routes with active danger-level alerts.',
                ),
              ),
              const ListTile(
                leading: Icon(Icons.gradient_rounded),
                title: Text('Weather tint'),
                subtitle: Text(
                  'Subtle color wash reflects current conditions (rain, sun, clouds).',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _scheduleMapTilePreloadIfNeeded(WidgetRef ref) {
    if (_didPreloadTiles) return;
    _didPreloadTiles = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final favs = ref.read(favoritesProvider);
      final loc = ref.read(userLocationProvider).valueOrNull;
      final pts = <LatLng>[
        if (loc != null) loc,
        ...favs.map(FavoriteRouteMap.anchorForFavorite),
        const LatLng(AppConstants.defaultLatitude, AppConstants.defaultLongitude),
      ];
      final bounds = LatLngBounds.fromPoints(pts);
      bounds.extend(
        LatLng(bounds.southWest.latitude - 0.03, bounds.southWest.longitude - 0.03),
      );
      bounds.extend(
        LatLng(bounds.northEast.latitude + 0.03, bounds.northEast.longitude + 0.03),
      );
      final urls = MapTilePreloadService.tileUrlsForBounds(bounds);
      unawaited(MapTilePreloadService.instance.preloadUrls(urls));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stream = ref.watch(vehiclesStreamProvider);
    final userLocationAsync = ref.watch(userLocationProvider);
    final favorites = ref.watch(favoritesProvider);
    final selectedFavoriteId = ref.watch(selectedFavoriteIdProvider);
    final selectedVehicleId = ref.watch(selectedVehicleIdProvider);
    final bookedRouteIds = ref.watch(activeBookedRouteIdsProvider);
    final routesList =
        ref.watch(routesProvider).valueOrNull ?? const <TransportRoute>[];
    final alertsList =
        ref.watch(alertsProvider).valueOrNull ?? const <TransportAlert>[];
    final favoritePulse = ref.watch(voiceFavoritePulseProvider);
    final delayAsync = ref.watch(homeDelayPredictionProvider);
    final DelayPrediction? fleetDelay = delayAsync.valueOrNull;
    final panicActive = ref.watch(panicActiveProvider);
    final LatLng? panicPoint = ref.watch(panicLocationStreamProvider).valueOrNull ??
        EmergencyService.instance.lastPanicLocation;
    final LatLng? sosMapPoint = panicActive ? panicPoint : null;

    ref.listen<String?>(selectedFavoriteIdProvider, (prev, next) {
      if (next == null) return;
      for (final f in ref.read(favoritesProvider)) {
        if (f.id == next) {
          final p = FavoriteRouteMap.anchorForFavorite(f);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _runCameraAnimation(p, 15);
          });
          break;
        }
      }
    });

    ref.listen<String?>(selectedVehicleIdProvider, (prev, next) {
      if (next == null) return;
      final list = ref.read(vehiclesStreamProvider).valueOrNull;
      if (list == null) return;
      final v = _vehicleById(list, next);
      if (v == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _runCameraAnimation(LatLng(v.latitude, v.longitude), 15);
        }
      });
    });

    ref.listen(vehiclesStreamProvider, (prev, next) {
      final id = ref.read(selectedVehicleIdProvider);
      if (id == null) return;
      next.whenData((list) {
        final v = _vehicleById(list, id);
        if (v == null) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _runCameraAnimation(LatLng(v.latitude, v.longitude), 15);
          }
        });
      });
    });

    ref.listen(userLocationProvider, (_, next) {
      next.whenData((loc) {
        if (loc != null && !_hasCentered) {
          _runCameraAnimation(loc, 14.0);
          _hasCentered = true;
        }
      });
    });

    final online = ref.watch(deviceOnlineProvider);
    final weatherTint =
        _weatherMapTint(ref.watch(weatherProvider).valueOrNull);
    final showLocDenied = userLocationAsync.maybeWhen(
      data: (loc) => loc == null,
      orElse: () => false,
    );

    final center = userLocationAsync.maybeWhen(
          data: (l) => l,
          orElse: () => const LatLng(
              AppConstants.defaultLatitude, AppConstants.defaultLongitude),
        ) ??
        const LatLng(
            AppConstants.defaultLatitude, AppConstants.defaultLongitude);

    final vehiclesList = stream.valueOrNull ?? const <Vehicle>[];
    final overlayOpen = selectedVehicleId != null;

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Live tracking'),
              actions: [
                const SosPanicToolbarChip(),
                IconButton(
                  onPressed: () => ref.invalidate(vehiclesStreamProvider),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
      body: SafeArea(
        top: !widget.embedded,
        child: Column(
          children: [
            const OfflineRibbon(),
            Expanded(
              child: Stack(
                children: [
                  stream.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => StatePlaceholder(
                icon: Icons.cloud_off_rounded,
                title: 'Realtime stream unavailable',
                message: e.toString(),
                onRetry: () => ref.invalidate(vehiclesStreamProvider),
              ),
              data: (vehicles) {
                _scheduleMapTilePreloadIfNeeded(ref);
                final nowMs = DateTime.now().millisecondsSinceEpoch;
                _vehicleLerper.sync(vehicles, nowMs);
                final mapTheme = Theme.of(context);
                final userDot = mapTheme.colorScheme.primary;
                final favLines =
                    _favoritePolylines(favorites, selectedFavoriteId);
                final selectedV = _vehicleById(vehicles, selectedVehicleId);
                final routeLine =
                    _selectedVehicleRoutePolyline(selectedV, routesList);
                final dangerPolylines =
                    _dangerCorridorPolylines(routesList, alertsList);
                final fd = fleetDelay;
                final vehicleMarkers = <Marker>[
                  for (final v in vehicles)
                    Marker(
                      point: _vehicleLerper.positionFor(v, nowMs),
                      width: 66,
                      height: 78,
                      alignment: Alignment.center,
                      child: Semantics(
                        label:
                            '${v.transportType.label} ${v.plateNumber}. Route ${v.routeName ?? "unnamed"}. About ${_etaHint(v, center)} from map center.',
                        button: true,
                        child: GestureDetector(
                          onTap: () {
                            ref
                                .read(selectedFavoriteIdProvider.notifier)
                                .state = null;
                            ref
                                .read(selectedVehicleIdProvider.notifier)
                                .state = v.id;
                          },
                          onLongPress: () => showVehicleMapDetailSheet(
                            context,
                            vehicle: v,
                            myLocation: center,
                            delayPrediction: fd,
                            showBookedBadge: v.routeId != null &&
                                bookedRouteIds.contains(v.routeId),
                          ),
                          child: _VehicleMarker(
                            key: ValueKey(v.id),
                            vehicle: v,
                            selected: v.id == selectedVehicleId,
                            etaLabel: _etaHint(v, center),
                            delayBadgeMinutes: fd != null &&
                                    AIPredictionService.instance
                                        .vehicleShowsDelayRisk(v, fd)
                                ? fd.delayMinutes
                                : null,
                            bookedOnRoute: v.routeId != null &&
                                bookedRouteIds.contains(v.routeId),
                            delayRisk: fd != null &&
                                AIPredictionService.instance
                                    .vehicleShowsDelayRisk(v, fd),
                          ),
                        ),
                      ),
                    ),
                ];

                return RepaintBoundary(
                  child: FlutterMap(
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
                  const SmartTransportTileLayer(
                    userAgentPackageName: 'com.example.smart_transport',
                  ),
                  if (dangerPolylines.isNotEmpty)
                    PolylineLayer(
                      polylines: dangerPolylines,
                    ),
                  CircleLayer(
                    circles: userLocationAsync.maybeWhen(
                      data: (loc) => loc == null
                          ? []
                          : [
                              CircleMarker(
                                point: loc,
                                radius: 30,
                                color: userDot.withValues(alpha: 0.15),
                                borderColor: userDot.withValues(alpha: 0.4),
                                borderStrokeWidth: 1.5,
                                useRadiusInMeter: true,
                              ),
                            ],
                      orElse: () => [],
                    ),
                  ),
                  MarkerLayer(
                    markers: userLocationAsync.maybeWhen(
                      data: (loc) => loc == null
                          ? []
                          : [
                              Marker(
                                point: loc,
                                width: 20,
                                height: 20,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: userDot,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            userDot.withValues(alpha: 0.4),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                      orElse: () => [],
                    ),
                  ),
                  if (sosMapPoint case final p?) ...[
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: p,
                          radius: 55,
                          color: Colors.red.withValues(alpha: 0.2),
                          borderColor: Colors.redAccent,
                          borderStrokeWidth: 2,
                          useRadiusInMeter: false,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: p,
                          width: 48,
                          height: 48,
                          child: Semantics(
                            label: 'SOS emergency location marker',
                            child: const Icon(
                              Icons.emergency_share_rounded,
                              color: Color(0xFFB71C1C),
                              size: 36,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (favLines.isNotEmpty)
                    PolylineLayer(
                      polylines: favLines,
                    ),
                  if (routeLine != null)
                    PolylineLayer(
                      polylines: [routeLine],
                    ),
                  MarkerLayer(
                    markers: [
                      for (final a in alertsList)
                        Marker(
                          point: _alertAnchorOnMap(
                            a,
                            routesList,
                            vehicles,
                            center,
                          ),
                          width: 40,
                          height: 40,
                          child: Semantics(
                            label:
                                'Transit alert: ${a.title}. ${a.message}. Severity ${a.severity.name}.',
                            child: Tooltip(
                              message: '${a.title}\n${a.message}',
                              child: Icon(
                                _alertSeverityIcon(a.severity),
                                color: switch (a.severity) {
                                  AlertSeverity.info => AppColors.info,
                                  AlertSeverity.warning => AppColors.warning,
                                  AlertSeverity.danger => AppColors.danger,
                                },
                                size: 34,
                                shadows: const [
                                  Shadow(
                                    color: Colors.white,
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  MarkerClusterLayerWidget(
                    options: MarkerClusterLayerOptions(
                      markers: vehicleMarkers,
                      maxClusterRadius: 78,
                      disableClusteringAtZoom: 16,
                      size: const Size(48, 48),
                      alignment: Alignment.center,
                      markerChildBehavior: true,
                      zoomToBoundsOnClick: true,
                      centerMarkerOnClick: false,
                      spiderfyCluster: true,
                      builder: (context, markers) {
                        return Semantics(
                          label:
                              'Cluster of ${markers.length} nearby vehicles. Double tap map to zoom or expand cluster.',
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                markers.length.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  MarkerLayer(
                    markers: [
                      for (final f in favorites)
                        Marker(
                          point: FavoriteRouteMap.anchorForFavorite(f),
                          width: 46,
                          height: 46,
                          child: GestureDetector(
                            onTap: () {
                              final isSel = selectedFavoriteId == f.id;
                              ref
                                  .read(selectedFavoriteIdProvider.notifier)
                                  .state = isSel ? null : f.id;
                              ref
                                  .read(selectedVehicleIdProvider.notifier)
                                  .state = null;
                              final p = FavoriteRouteMap.anchorForFavorite(f);
                              _runCameraAnimation(p, 15);
                            },
                            child: _FavoriteStarMarker(
                              selected: selectedFavoriteId == f.id,
                              pulse: favoritePulse,
                            ),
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
                );
              },
            ),

            if (weatherTint != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: weatherTint),
                  ),
                ),
              ),

            if (!online || showLocDenied)
              Positioned(
                top: widget.embedded ? 48 : 10,
                left: 12,
                right: 12,
                child: IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!online)
                        const _MapStatusChip(
                          icon: Icons.wifi_off_rounded,
                          text:
                              'Offline — showing cached map tiles where available. Pan and zoom to preloaded areas.',
                          color: AppColors.warning,
                        ),
                      if (showLocDenied) ...[
                        if (!online) const SizedBox(height: 8),
                        const _MapStatusChip(
                          icon: Icons.location_off_rounded,
                          text:
                              'Location unavailable. Enable location for live GPS and recenter.',
                          color: AppColors.info,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            const SosPanicMapOverlay(),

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
                        boxShadow: theme.brightness == Brightness.dark
                            ? null
                            : [
                                BoxShadow(
                                  color:
                                      Colors.black.withValues(alpha: 0.07),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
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
                    if (fleetDelay case final d?) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: d.level.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: d.level.color.withValues(alpha: 0.4),
                          ),
                          boxShadow: theme.brightness == Brightness.dark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black
                                        .withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              d.level.icon,
                              size: 16,
                              color: d.level.color,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '+${d.delayMinutes}m',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: d.level.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (panicActive) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB71C1C).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFB71C1C),
                          ),
                          boxShadow: theme.brightness == Brightness.dark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black
                                        .withValues(alpha: 0.06),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emergency_share_rounded,
                                size: 16, color: Color(0xFFB71C1C)),
                            const SizedBox(width: 6),
                            Text(
                              'SOS',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFFB71C1C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            Positioned(
              bottom: overlayOpen ? 350 : 200,
              right: 16,
              child: FloatingActionButton.small(
                heroTag: 'map_legend',
                tooltip: 'Map legend',
                onPressed: _openMapLegend,
                child: const Icon(Icons.layers_outlined),
              ),
            ),

            // Recenter FAB
            Positioned(
              bottom: overlayOpen ? 220 : 80,
              right: 16,
              child: FloatingActionButton.small(
                heroTag: 'recenter',
                onPressed: () async {
                  final loc = ref.read(userLocationProvider).valueOrNull;
                  if (loc != null) {
                    _runCameraAnimation(loc, 15.0);
                  } else {
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Location is unavailable. Enable it in system settings to recenter the map.',
                        ),
                        action: SnackBarAction(
                          label: 'Settings',
                          onPressed: openAppSettings,
                        ),
                      ),
                    );
                  }
                },
                child: const Icon(Icons.my_location_rounded),
              ),
            ),

            Positioned(
              bottom: overlayOpen ? 280 : 140,
              right: 16,
              child: const SosButton(),
            ),

            // Horizontal vehicle strip (map–card sync)
            if (vehiclesList.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: overlayOpen ? 188 : 72,
                height: 124,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          theme.scaffoldBackgroundColor.withValues(alpha: 0),
                          theme.scaffoldBackgroundColor.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        height: 118,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                          itemCount: vehiclesList.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, i) {
                            final v = vehiclesList[i];
                            final dist = GeoUtils.haversineMeters(
                              center.latitude,
                              center.longitude,
                              v.latitude,
                              v.longitude,
                            );
                            final d = fleetDelay;
                            final showDelay = d != null &&
                                AIPredictionService.instance
                                    .vehicleShowsDelayRisk(v, d);
                            final showBooked = v.routeId != null &&
                                bookedRouteIds.contains(v.routeId);
                            return SizedBox(
                              width: 300,
                              child: VehicleCard(
                                vehicle: v,
                                distanceMeters: dist,
                                selected: v.id == selectedVehicleId,
                                delayLabel:
                                    showDelay ? '+${d.delayMinutes}m' : null,
                                delayColor:
                                    showDelay ? d.level.color : null,
                                showBookedBadge: showBooked,
                                onLongPress: () =>
                                    showVehiclePreviewSheet(context, ref, v),
                                onTap: () {
                                  ref
                                      .read(selectedFavoriteIdProvider
                                          .notifier)
                                      .state = null;
                                  ref
                                      .read(selectedVehicleIdProvider
                                          .notifier)
                                      .state = v.id;
                                  _runCameraAnimation(
                                    LatLng(v.latitude, v.longitude),
                                    15,
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
              ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapStatusChip extends StatelessWidget {
  const _MapStatusChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteStarMarker extends StatelessWidget {
  const _FavoriteStarMarker({required this.selected, this.pulse = false});

  final bool selected;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: pulse ? 1.12 : 1,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(
            color: selected ? AppColors.tertiary : AppColors.primary,
            width: selected ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
            ),
          ],
        ),
        child: Icon(
          Icons.star_rounded,
          color: selected ? AppColors.tertiary : AppColors.primary,
          size: selected ? 28 : 22,
        ),
      ),
    );
  }
}

class _VehicleMarker extends StatelessWidget {
  const _VehicleMarker({
    super.key,
    required this.vehicle,
    required this.selected,
    required this.delayRisk,
    required this.etaLabel,
    this.delayBadgeMinutes,
    this.bookedOnRoute = false,
  });

  final Vehicle vehicle;
  final bool selected;
  final bool delayRisk;
  final bool bookedOnRoute;
  final String etaLabel;
  final int? delayBadgeMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ringColor = delayRisk
        ? AppColors.warning
        : bookedOnRoute
            ? AppColors.success
            : selected
                ? AppColors.primary
                : Colors.transparent;

    final etaText = delayBadgeMinutes != null
        ? '$etaLabel · +${delayBadgeMinutes}m'
        : etaLabel;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: ringColor,
              width: (selected || delayRisk || bookedOnRoute) ? 3 : 0,
            ),
            boxShadow: delayRisk
                ? [
                    BoxShadow(
                      color: AppColors.warning.withValues(alpha: 0.45),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : bookedOnRoute
                    ? [
                        BoxShadow(
                          color: AppColors.success.withValues(alpha: 0.4),
                          blurRadius: 8,
                          spreadRadius: 0.5,
                        ),
                      ]
                    : null,
          ),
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
              if (delayRisk)
                const Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppColors.warning,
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
        ),
        const SizedBox(height: 2),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white24),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Text(
              etaText,
              style: theme.textTheme.labelSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11,
                height: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
