import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../features/aaci/providers/aaci_providers.dart';
import '../../features/aaci/widgets/aaci_insight_card.dart';
import '../../features/aaci/widgets/adaptive_mode_indicator.dart';
import '../../models/delay_prediction.dart';
import '../../models/transport_models.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/cards/vehicle_card.dart';
import '../../widgets/common/common_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(weatherProvider);
            ref.invalidate(homeDelayPredictionProvider);
            ref.invalidate(vehiclesStreamProvider);
            ref.invalidate(alertsProvider);
            ref.invalidate(aaciContextProvider);
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // Greeting + profile
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Formatters.greeting(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.displayName ?? 'Rider',
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const AdaptiveModeIndicator(),
                  const SizedBox(width: 8),
                  SoftIconButton(
                    icon: Icons.mic_none_rounded,
                    tooltip: 'Voice assistant',
                    onTap: () => context.push('/home/voice'),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => context.push('/home/profile'),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.primary
                          .withValues(alpha: 0.15),
                      child: Text(
                        user?.initials ?? 'R',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Weather + AI cards
              const _WeatherCard(),
              const SizedBox(height: 14),
              const _DelayPredictionCard(),
              const SizedBox(height: 14),
              const AACIInsightCard(),

              const SizedBox(height: 22),
              const SectionHeader(title: 'Quick actions'),
              const SizedBox(height: 8),
              const _QuickActions(),

              const SizedBox(height: 22),
              SectionHeader(
                title: 'Active alerts',
                action: TextButton(
                  onPressed: () => context.push('/home/alerts'),
                  child: const Text('See all'),
                ),
              ),
              const _AlertsPreview(),

              const SizedBox(height: 22),
              SectionHeader(
                title: 'Nearby vehicles',
                action: TextButton(
                  onPressed: () => context.push('/home/tracking'),
                  child: const Text('Live map'),
                ),
              ),
              const _NearbyVehicles(),

              const SizedBox(height: 22),
              const SectionHeader(title: 'Favorite routes'),
              const _FavoritesRow(),
            ]
                .animate(interval: 60.ms)
                .fadeIn(duration: 350.ms)
                .slideY(begin: 0.04, end: 0),
          ),
        ),
      ),
    );
  }
}

// ---- Weather card ---------------------------------------------------------

class _WeatherCard extends ConsumerWidget {
  const _WeatherCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    return weather.when(
      loading: () => const SkeletonBlock(height: 110, radius: 22),
      error: (_, __) => GradientCard(
        child: const Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 32),
            SizedBox(width: 12),
            Expanded(child: Text('Weather unavailable')),
          ],
        ),
      ),
      data: (w) => GradientCard(
        gradient: AppColors.sunsetGradient,
        child: Row(
          children: [
            const Icon(Icons.wb_sunny_rounded, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${w.temperature.toStringAsFixed(0)}° • ${w.condition}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${w.location} • Humidity ${w.humidity}% • Wind ${w.windSpeed.toStringAsFixed(1)} m/s',
                    style: const TextStyle(color: Colors.white70),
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

// ---- AI delay prediction card ---------------------------------------------

class _DelayPredictionCard extends ConsumerWidget {
  const _DelayPredictionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prediction = ref.watch(homeDelayPredictionProvider);
    final theme = Theme.of(context);

    return prediction.when(
      loading: () => const SkeletonBlock(height: 130, radius: 22),
      error: (_, __) => const SizedBox.shrink(),
      data: (DelayPrediction p) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        color: p.level.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(p.level.icon,
                          color: p.level.color, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Delay Prediction',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            p.level.label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: 'Conf. ${p.confidenceLabel}',
                      color: AppColors.info,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  p.recommendation,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: (p.delayPercentage / 100).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: theme.dividerColor,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(p.level.color),
                  borderRadius: BorderRadius.circular(8),
                ),
                if (p.factors.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: p.factors
                        .map((f) => Chip(
                              label: Text(f),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---- Quick actions --------------------------------------------------------

class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = [
      _QAItem(
        icon: Icons.alt_route_rounded,
        label: 'Plan route',
        color: AppColors.primary,
        onTap: () => context.push('/home/planner'),
      ),
      _QAItem(
        icon: Icons.qr_code_scanner_rounded,
        label: 'Scan ticket',
        color: AppColors.success,
        onTap: () => context.push('/home/scanner'),
      ),
      _QAItem(
        icon: Icons.location_on_rounded,
        label: 'Live map',
        color: AppColors.warning,
        onTap: () => context.push('/home/tracking'),
      ),
      _QAItem(
        icon: Icons.admin_panel_settings_rounded,
        label: 'Admin',
        color: AppColors.tertiary,
        onTap: () => context.push('/home/admin'),
      ),
    ];

    return GridView.count(
      crossAxisCount: 4,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.85,
      children: actions
          .map((a) => InkWell(
                onTap: a.onTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: a.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(a.icon, color: a.color, size: 22),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class _QAItem {
  _QAItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

// ---- Alerts preview -------------------------------------------------------

class _AlertsPreview extends ConsumerWidget {
  const _AlertsPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertsProvider);
    final theme = Theme.of(context);

    return alerts.when(
      loading: () => const SkeletonBlock(height: 80, radius: 16),
      error: (_, __) => const SizedBox.shrink(),
      data: (List<TransportAlert> list) {
        if (list.isEmpty) {
          return const StatePlaceholder(
            icon: Icons.notifications_off_outlined,
            title: 'All clear',
            message: 'No active alerts in your area.',
          );
        }
        return Column(
          children: list.take(2).map((a) {
            final color = switch (a.severity) {
              AlertSeverity.info => AppColors.info,
              AlertSeverity.warning => AppColors.warning,
              AlertSeverity.danger => AppColors.danger,
            };
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  leading: Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.report_gmailerrorred_rounded,
                        color: color),
                  ),
                  title: Text(a.title,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    a.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: a.createdAt != null
                      ? Text(
                          Formatters.relativeTime(a.createdAt!),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      : null,
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ---- Nearby vehicles ------------------------------------------------------

class _NearbyVehicles extends ConsumerWidget {
  const _NearbyVehicles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(vehiclesStreamProvider);
    return stream.when(
      loading: () => const SkeletonBlock(height: 92, radius: 18),
      error: (_, __) => const StatePlaceholder(
        icon: Icons.error_outline,
        title: 'Could not load vehicles',
      ),
      data: (vehicles) {
        if (vehicles.isEmpty) {
          return const StatePlaceholder(
            icon: Icons.directions_bus_outlined,
            title: 'No vehicles nearby',
          );
        }
        return Column(
          children: vehicles
              .take(3)
              .map((v) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: VehicleCard(vehicle: v),
                  ))
              .toList(),
        );
      },
    );
  }
}

// ---- Favorites row --------------------------------------------------------

class _FavoritesRow extends ConsumerWidget {
  const _FavoritesRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favoritesProvider);
    final theme = Theme.of(context);

    if (favs.isEmpty) {
      return const StatePlaceholder(
        icon: Icons.star_border_rounded,
        title: 'No favorites yet',
        message: 'Plan a trip and tap the star to save it for later.',
      );
    }
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: favs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final f = favs[i];
          return Container(
            width: 220,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: AppColors.tertiary, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        f.label ?? 'Favorite',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  '${f.origin} → ${f.destination}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
