import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/transport_models.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../repositories/tickets_repository.dart';
import '../../services/demo_data_service.dart';
import '../../services/routing_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common/common_widgets.dart';

class RoutePlannerScreen extends ConsumerStatefulWidget {
  const RoutePlannerScreen({super.key});

  @override
  ConsumerState<RoutePlannerScreen> createState() =>
      _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends ConsumerState<RoutePlannerScreen> {
  final _from = TextEditingController(text: 'Durban Station');
  final _to = TextEditingController(text: 'Gateway Mall');
  String _transportType = 'taxi';
  bool _planning = false;
  List<RoutePlan> _plans = const [];
  RoutePlan? _selected;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _plan() async {
    if (_from.text.trim().isEmpty || _to.text.trim().isEmpty) return;
    setState(() {
      _planning = true;
      _plans = const [];
      _selected = null;
    });
    final origin = _resolve(_from.text);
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
    );
    ref.invalidate(userTicketsProvider);
    ref.read(authProvider.notifier).awardPoints(AppConstants.pointsPerTrip);
    if (!mounted) return;
    context.push('/home/ticket/${ticket.id}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
            // Form
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                children: [
                  TextField(
                    controller: _from,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      prefixIcon: Icon(Icons.trip_origin_rounded),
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

            const SizedBox(height: 16),

            // Map preview
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      : FlutterMap(
                          options: MapOptions(
                            initialCenter: _selected!.points.first,
                            initialZoom: 13,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.pinchZoom |
                                  InteractiveFlag.drag,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: AppConstants.mapTileUrl,
                              userAgentPackageName:
                                  'com.example.smart_transport',
                            ),
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: _selected!.points,
                                  color: AppColors.primary,
                                  strokeWidth: 5,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _selected!.points.first,
                                  width: 24,
                                  height: 24,
                                  child: const _PointDot(
                                      color: AppColors.success),
                                ),
                                Marker(
                                  point: _selected!.points.last,
                                  width: 24,
                                  height: 24,
                                  child: const _PointDot(
                                      color: AppColors.danger),
                                ),
                              ],
                            ),
                          ],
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
                          onTap: () => setState(() => _selected = p),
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
  const _PointDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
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
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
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
