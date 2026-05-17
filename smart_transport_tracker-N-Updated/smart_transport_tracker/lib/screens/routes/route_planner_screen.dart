import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../providers/app_providers.dart';
import '../../providers/connectivity_providers.dart';
import '../../providers/data_providers.dart';
import '../../repositories/tickets_repository.dart';
import '../../services/demo_data_service.dart';
import '../../services/location_service.dart';
import '../../services/routing_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/offline_ribbon.dart';
import '../../widgets/maps/smart_transport_tile_layer.dart';

class RoutePlannerScreen extends ConsumerStatefulWidget {
  const RoutePlannerScreen({super.key});

  @override
  ConsumerState<RoutePlannerScreen> createState() =>
      _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends ConsumerState<RoutePlannerScreen>
    with SingleTickerProviderStateMixin {
  final _from = TextEditingController(text: 'Durban Station');
  final _to = TextEditingController(text: 'Gateway Mall');
  String _transportType = 'taxi';
  bool _planning = false;
  bool _fetchingLocation = false;
  /// GPS origin when the user taps "Use current location".
  LatLng? _originCoords;
  List<RoutePlan> _plans = const [];
  RoutePlan? _selected;

  late final AnimationController _polylineCtrl;
  late final Animation<double> _polylineAnim;

  static const _distance = Distance();

  @override
  void initState() {
    super.initState();
    _polylineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _polylineAnim = CurvedAnimation(
      parent: _polylineCtrl,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _polylineCtrl.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _selectRoute(RoutePlan plan) {
    setState(() => _selected = plan);
    _polylineCtrl.forward(from: 0);
  }

  List<LatLng> _animatedPoints(List<LatLng> points, double t) {
    if (points.isEmpty) return [];
    final n = (points.length * t).round().clamp(1, points.length);
    return points.take(n).toList();
  }

  Future<void> _plan() async {
    if (_from.text.trim().isEmpty || _to.text.trim().isEmpty) return;
    setState(() {
      _planning = true;
      _plans = const [];
      _selected = null;
    });
    final origin = _originCoords ?? _resolve(_from.text);
    final destination = _resolve(_to.text);
    final results = await RoutingService.instance.planRoute(
      origin: origin,
      destination: destination,
      transportType: _transportType,
    );
    if (!mounted) return;
    setState(() {
      _plans = results;
      _selected = results.isNotEmpty ? results.first : null;
      _planning = false;
    });
    if (results.isNotEmpty) {
      _polylineCtrl.forward(from: 0);
    }
  }

  /// Resolve a free-text query to an approximate `LatLng`.
  /// Real implementation would call the geocoding API; here we
  /// look up demo stops first and fall back to the city centre.
  LatLng _resolve(String query) {
    final demo = DemoDataService.instance.stops;
    final match = demo.firstWhere(
      (s) => s.name.toLowerCase().contains(query.toLowerCase()),
      orElse: () => demo.first,
    );
    return LatLng(match.latitude, match.longitude);
  }

  /// Friendly label: nearest known stop, or a generic current-location label.
  String _labelForPosition(LatLng position) {
    final stops = DemoDataService.instance.stops;
    TransportStop? nearest;
    var bestM = double.infinity;
    for (final stop in stops) {
      final m = _distance(
        position,
        LatLng(stop.latitude, stop.longitude),
      );
      if (m < bestM) {
        bestM = m;
        nearest = stop;
      }
    }
    if (nearest != null && bestM < 1500) {
      return nearest.name;
    }
    return 'My location';
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _fetchingLocation = true);
    final service = LocationService.instance;
    final granted = await service.requestPermission();
    if (!granted) {
      if (!mounted) return;
      setState(() => _fetchingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location permission is off. Enable it in app settings, '
            'or type a place name.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    LatLng? coords;
    try {
      final pos = await service.getCurrentPosition().timeout(
        const Duration(seconds: 12),
      );
      if (pos != null) {
        coords = LatLng(pos.latitude, pos.longitude);
      }
    } catch (_) {
      coords = null;
    }

    if (coords == null) {
      final fallback = await service.getCurrentLocation();
      coords = fallback.dataOrNull;
    }

    if (!mounted) return;
    setState(() => _fetchingLocation = false);

    if (coords == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not read GPS. On the emulator, open Extended controls → '
            'Location, set a point, then tap SET LOCATION.',
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    setState(() {
      _originCoords = coords;
      _from.text = _labelForPosition(coords!);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('From set to ${_from.text}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveFavorite() async {
    await ref.read(favoritesProvider.notifier).add(
          origin: _from.text.trim(),
          destination: _to.text.trim(),
          label: '${_from.text.trim()} → ${_to.text.trim()}',
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added to favorites')),
    );
  }

  Future<void> _buyTicket(RoutePlan plan) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final ticket = await TicketsRepository.instance.purchaseTicket(
      userId: user.id,
      routeName: '${_from.text.trim()} → ${_to.text.trim()}',
      origin: _from.text.trim(),
      destination: _to.text.trim(),
      fare: plan.fare,
      transportType: plan.transportType,
      paymentMethod: 'card',
    );
    ref.invalidate(userTicketsProvider);
    ref.read(authProvider.notifier).awardPoints(AppConstants.pointsPerTrip);
    if (!mounted) return;
    context.pushReplacement('/home/booking-confirmation', extra: ticket);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final online = ref.watch(deviceOnlineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan a trip'),
        actions: [
          if (_plans.isNotEmpty)
            IconButton(
              tooltip: 'Save favorite',
              onPressed: _saveFavorite,
              icon: const Icon(Icons.star_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineRibbon(),
            // Form
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: PremiumCard(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                radius: 20,
                child: Column(
                  children: [
                    TextField(
                      controller: _from,
                      onChanged: (_) {
                        if (_originCoords != null) {
                          setState(() => _originCoords = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'From',
                        prefixIcon: const Icon(Icons.trip_origin_rounded),
                        suffixIcon: _fetchingLocation
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Use current location',
                                icon: const Icon(Icons.my_location_rounded),
                                onPressed: _useCurrentLocation,
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _to,
                      decoration: const InputDecoration(
                        labelText: 'To',
                        prefixIcon: Icon(Icons.location_on_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final t in const [
                            'taxi',
                            'minibus',
                            'bus',
                            'rapid'
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(t[0].toUpperCase() + t.substring(1)),
                                selected: _transportType == t,
                                onSelected: (_) =>
                                    setState(() => _transportType = t),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _planning ? null : _plan,
                      icon: _planning
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.search_rounded),
                      label: Text(_planning ? 'Planning…' : 'Find routes'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Map preview
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PremiumCard(
                padding: EdgeInsets.zero,
                radius: 18,
                showBorder: false,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 220,
                    child: _selected == null
                        ? Container(
                            color: theme.dividerColor.withValues(alpha: 0.3),
                            alignment: Alignment.center,
                            child: const Text('Plan a trip to see the map'),
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              FlutterMap(
                                options: MapOptions(
                                  initialCenter: _selected!.points.first,
                                  initialZoom: 13,
                                  interactionOptions: const InteractionOptions(
                                    flags: InteractiveFlag.pinchZoom |
                                        InteractiveFlag.drag,
                                  ),
                                ),
                                children: [
                                  const SmartTransportTileLayer(
                                    userAgentPackageName:
                                        'com.example.smart_transport',
                                  ),
                                  AnimatedBuilder(
                                    animation: _polylineAnim,
                                    builder: (context, _) {
                                      return PolylineLayer(
                                        polylines: [
                                          for (final p in _plans)
                                            if (p.points.length >= 2)
                                              Polyline(
                                                points: p.id == _selected!.id
                                                    ? _animatedPoints(
                                                        p.points,
                                                        _polylineAnim.value,
                                                      )
                                                    : p.points,
                                                color: p.id == _selected!.id
                                                    ? AppColors.secondary
                                                    : AppColors.primary
                                                        .withValues(
                                                            alpha: 0.35),
                                                strokeWidth: p.id ==
                                                        _selected!.id
                                                    ? 6
                                                    : 3.5,
                                                borderStrokeWidth: p.id ==
                                                        _selected!.id
                                                    ? 2
                                                    : 1,
                                                borderColor: AppThemeColors
                                                    .navyPrimary
                                                    .withValues(alpha: 0.55),
                                                isDotted:
                                                    p.id != _selected!.id,
                                              ),
                                        ],
                                      );
                                    },
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      Marker(
                                        point: _selected!.points.first,
                                        width: 28,
                                        height: 28,
                                        child: Semantics(
                                          label: 'Trip start',
                                          child: const _PointDot(
                                            color: AppColors.success,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                      Marker(
                                        point: _selected!.points.last,
                                        width: 28,
                                        height: 28,
                                        child: Semantics(
                                          label: 'Trip end',
                                          child: const _PointDot(
                                            color: AppColors.danger,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (!online)
                                Positioned(
                                  left: 8,
                                  right: 8,
                                  top: 8,
                                  child: IgnorePointer(
                                    child: Material(
                                      borderRadius: BorderRadius.circular(10),
                                      color: theme.colorScheme.surface
                                          .withValues(alpha: 0.92),
                                      elevation: 1,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        child: Text(
                                          'Offline — map shows cached tiles only where you have visited before.',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Route alternatives
            Expanded(
              child: _plans.isEmpty
                  ? const StatePlaceholder(
                      icon: Icons.alt_route_rounded,
                      title: 'Plan your first trip',
                      message: 'Choose a starting point and destination above.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _plans.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = _plans[i];
                        final isSelected = p.id == _selected?.id;
                        return _RoutePlanCard(
                          plan: p,
                          selected: isSelected,
                          onTap: () => _selectRoute(p),
                          onBuy: () => _buyTicket(p),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PointDot extends StatelessWidget {
  const _PointDot({
    required this.color,
    this.shape = BoxShape.circle,
  });

  final Color color;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: shape,
        border: Border.all(color: Colors.white, width: 3),
      ),
    );
  }
}

class _RoutePlanCard extends StatelessWidget {
  const _RoutePlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
    required this.onBuy,
  });

  final RoutePlan plan;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.primary : theme.dividerColor,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.alt_route_rounded,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(plan.summary,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          '${Formatters.distance(plan.distanceMeters)} • ${Formatters.duration(plan.duration)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    Formatters.currency(plan.fare),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onTap,
                      child: const Text('Preview'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onBuy,
                      icon: const Icon(Icons.confirmation_number_outlined, size: 18),
                      label: const Text('Buy ticket'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
