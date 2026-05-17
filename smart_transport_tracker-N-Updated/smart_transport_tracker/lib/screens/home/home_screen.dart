import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../models/delay_prediction.dart';
import '../../models/transport_models.dart';
import '../../models/vehicle.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../services/data_freshness_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cards/vehicle_card.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/commuter_fixtures.dart';
import '../../widgets/demo_mode_banner.dart';
import '../../widgets/offline_ribbon.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          const OfflineRibbon(),
          const DemoModeBanner(),
          Expanded(
            child: SafeArea(
              child: RefreshIndicator(
                color: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.surface,
                displacement: 48,
                strokeWidth: 2.5,
                onRefresh: () async {
                  ref.invalidate(weatherProvider);
                  ref.invalidate(homeDelayPredictionProvider);
                  ref.invalidate(vehiclesStreamProvider);
                  ref.invalidate(alertsProvider);
                  ref.invalidate(routesProvider);
                  ref.invalidate(userTicketsProvider);
                  ref.read(dataFreshnessProvider.notifier).state =
                      DateTime.now();
                  await DataFreshnessService.touch();
                  await Future.delayed(const Duration(milliseconds: 500));
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    // Greeting + profile
              PremiumCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                radius: 22,
                child: Row(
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
                    SoftIconButton(
                      icon: Icons.mic_none_rounded,
                      tooltip: 'Voice assistant',
                      onTap: () {
                        final voiceOn =
                            ref.read(settingsProvider).voiceAssistantEnabled;
                        if (!voiceOn) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Voice assistant is turned off in Settings.',
                              ),
                              behavior: SnackBarBehavior.floating,
                              action: SnackBarAction(
                                label: 'Open',
                                onPressed: () =>
                                    context.push('/home/settings'),
                              ),
                            ),
                          );
                          return;
                        }
                        context.push('/home/voice');
                      },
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
              ),

              const SizedBox(height: 22),

              // Weather + AI cards
              const _WeatherCard(),
              const SizedBox(height: 14),
              const _DelayPredictionCard(),

              const SizedBox(height: 14),
              const NightCommuteBanner(),
              const SizedBox(height: 14),
              const TripTimelineCard(),
              const SizedBox(height: 14),
              const _PeakHoursStrip(),
              const SizedBox(height: 14),
              const OneTapCommuteBar(),

              const SizedBox(height: 22),
              const SectionHeader(title: 'Quick actions'),
              const SizedBox(height: 8),
              const PremiumCard(
                padding: EdgeInsets.all(12),
                radius: 22,
                child: _QuickActions(),
              ),
              const _MonthlySpendCard(),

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
              const _HomeDataFreshnessFooter(),
                  ]
                      .animate(interval: 60.ms)
                      .fadeIn(duration: 350.ms)
                      .slideY(begin: 0.04, end: 0),
                ),
              ),
            ),
          ),
        ],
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
      error: (_, __) => const GradientCard(
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 32),
            SizedBox(width: 12),
            Expanded(child: Text('Weather unavailable')),
          ],
        ),
      ),
      data: (w) => GradientCard(
        gradient: AppColors.cardGradient,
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
        return PremiumCard(
          padding: const EdgeInsets.all(18),
          radius: 22,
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
    final user = ref.watch(currentUserProvider);
    final actions = <_QAItem>[
      _QAItem(
        icon: Icons.alt_route_rounded,
        label: 'Plan route',
        color: AppThemeColors.navyPrimary,
        onTap: () => context.push('/home/planner'),
      ),

        _QAItem(
        icon: Icons.auto_awesome_rounded,
        label: 'AI Chat',
        color: AppColors.tertiary,
        onTap: () => context.push('/home/assistant'),
      ),
      _QAItem(
        icon: Icons.confirmation_number_outlined,
        label: 'My bookings',
        color: AppThemeColors.successText,
        onTap: () => context.push('/home/history'),
      ),
      _QAItem(
        icon: Icons.location_on_rounded,
        label: 'Live map',
        color: AppThemeColors.navyMid,
        onTap: () => context.push('/home/tracking'),
      ),
      _QAItem(
        icon: Icons.notifications_active_outlined,
        label: 'Alerts',
        color: AppThemeColors.infoText,
        onTap: () => context.push('/home/alerts'),
      ),
      if (user?.isAdmin == true)
        _QAItem(
          icon: Icons.admin_panel_settings_rounded,
          label: 'Admin',
          color: AppColors.tertiary,
          onTap: () => context.push('/admin'),
        ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        const spacing = 10.0;
        final n = actions.length;
        final cols = n == 5 ? 3 : 4;
        final rowW = c.maxWidth;
        final cellW = (rowW - spacing * (cols - 1)) / cols;

        Widget cell(_QAItem a) {
          final tile = InkWell(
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w600, height: 1.15),
                  ),
                ],
              ),
            ),
          );

          if (a.label == 'Live map') {
            return SizedBox(
              width: cellW,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  tile,
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Consumer(
                      builder: (context, ref, _) {
                        final vehicles = ref.watch(vehiclesStreamProvider);
                        return vehicles.maybeWhen(
                          data: (list) {
                            final active = list
                                .where((v) => v.status == VehicleStatus.active)
                                .length;
                            if (active == 0) {
                              return const SizedBox.shrink();
                            }
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppThemeColors.navyPrimary,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                '$active live',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            );
                          },
                          orElse: () => const SizedBox.shrink(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          }

          return SizedBox(width: cellW, child: tile);
        }

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          alignment: WrapAlignment.start,
          children: actions.map(cell).toList(),
        );
      },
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
      error: (_, __) => StatePlaceholder(
        icon: Icons.cloud_off_rounded,
        title: 'Alerts unavailable',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(alertsProvider),
      ),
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
                  onTap: () => context.push('/home/alerts'),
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
      error: (_, __) => StatePlaceholder(
        icon: Icons.error_outline,
        title: 'Could not load vehicles',
        message: 'Pull to refresh on the home screen, or try again.',
        onRetry: () => ref.invalidate(vehiclesStreamProvider),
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
                    child: VehicleCard(
                      vehicle: v,
                      onTap: () {
                        ref.read(selectedVehicleIdProvider.notifier).state =
                            v.id;
                        context.push('/home/tracking');
                      },
                    ),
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
      return StatePlaceholder(
        icon: Icons.star_border_rounded,
        title: 'No favorites yet',
        message: 'Plan a trip and tap the star to save it for later.',
        action: OutlinedButton.icon(
          onPressed: () => context.push('/home/planner'),
          icon: const Icon(Icons.alt_route_rounded, size: 18),
          label: const Text('Plan a trip'),
        ),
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
          return SizedBox(
            width: 220,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => context.push('/home/planner'),
                child: PremiumCard(
                  padding: const EdgeInsets.all(14),
                  radius: 18,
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
                          Icon(
                            Icons.chevron_right_rounded,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 22,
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
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---- Phase 8 fixtures -----------------------------------------------------

class _MonthlySpendCard extends ConsumerWidget {
  const _MonthlySpendCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(userTicketsProvider);

    return ticketsAsync.maybeWhen(
      data: (tickets) {
        final now = DateTime.now();
        final thisMonth = tickets.where((t) {
          final p = t.purchasedAt;
          return p != null &&
              p.year == now.year &&
              p.month == now.month;
        }).toList();

        final totalSpend = thisMonth.fold<double>(0, (sum, t) => sum + t.fare);
        final tripCount = thisMonth.length;

        if (tripCount == 0) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () => context.push('/home/history'),
          child: Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppThemeColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppThemeColors.borderLight,
                width: 0.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppThemeColors.infoBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: AppThemeColors.infoText,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'This month',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppThemeColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'R${totalSpend.toStringAsFixed(2)} · $tripCount '
                        'trip${tripCount == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppThemeColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppThemeColors.textHint,
                ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _PeakHoursStrip extends StatelessWidget {
  const _PeakHoursStrip();

  String _getStatus() {
    final h = DateTime.now().hour;
    if ((h >= 6 && h < 9) || (h >= 16 && h < 19)) return 'peak';
    if (h >= 22 || h < 5) return 'night';
    return 'offpeak';
  }

  @override
  Widget build(BuildContext context) {
    final status = _getStatus();

    final icon = status == 'peak'
        ? Icons.trending_up_rounded
        : status == 'night'
            ? Icons.nightlight_round
            : Icons.check_circle_outline_rounded;

    final label = status == 'peak'
        ? 'Peak hours — expect delays'
        : status == 'night'
            ? 'Night hours — limited services'
            : 'Off-peak — good time to travel';

    final detail = status == 'peak'
        ? 'Mon–Fri 06:00–09:00 and 16:00–19:00'
        : status == 'night'
            ? 'Fewer vehicles operating now'
            : 'Normal service levels';

    final bg = status == 'peak'
        ? const Color(0xFFFAEEDA)
        : status == 'night'
            ? const Color(0xFFEEEDFE)
            : const Color(0xFFDCFCE7);

    final color = status == 'peak'
        ? const Color(0xFF854F0B)
        : status == 'night'
            ? const Color(0xFF534AB7)
            : const Color(0xFF166534);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 11,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeDataFreshnessFooter extends ConsumerWidget {
  const _HomeDataFreshnessFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastSync = ref.watch(dataFreshnessProvider) ??
        DataFreshnessService.lastSync();
    if (lastSync == null) return const SizedBox.shrink();

    final diff = DateTime.now().difference(lastSync);
    final label = diff.inMinutes < 1
        ? 'Just now'
        : diff.inMinutes < 60
            ? '${diff.inMinutes} min ago'
            : '${diff.inHours}h ago';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.sync_rounded,
            size: 13,
            color: AppThemeColors.textHint,
          ),
          const SizedBox(width: 5),
          Text(
            'Last updated $label',
            style: const TextStyle(
              fontSize: 11,
              color: AppThemeColors.textHint,
            ),
          ),
        ],
      ),
    );
  }
}
