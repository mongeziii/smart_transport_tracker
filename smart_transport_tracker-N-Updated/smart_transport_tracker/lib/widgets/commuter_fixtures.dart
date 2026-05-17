import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/comfort_score.dart';
import '../core/utils/geo_utils.dart';
import '../models/vehicle.dart';
import '../providers/data_providers.dart';
import '../services/data_freshness_service.dart';
import '../services/demo_wallet_service.dart';
import '../services/local_storage_service.dart';
import 'common/common_widgets.dart';

/// Night-time nudge when the rider has an active ticket.
class NightCommuteBanner extends ConsumerWidget {
  const NightCommuteBanner({super.key});

  static bool _isLateNight() {
    final h = DateTime.now().hour;
    return h >= 21 || h <= 5;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_isLateNight()) return const SizedBox.shrink();

    final tickets = ref.watch(userTicketsProvider).valueOrNull;
    final hasActive = tickets?.any((t) => t.isValid) ?? false;
    if (!hasActive) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return PremiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      radius: 20,
      child: Row(
        children: [
          Icon(Icons.nightlight_round, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Late trip check-in',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'You have an active ticket. Open the live map if you want others to follow your journey.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () => context.go('/home/tracking'),
            child: const Text('Map'),
          ),
        ],
      ),
    );
  }
}

/// Lightweight “next step” summary using favorites, vehicles, and delay model.
class TripTimelineCard extends ConsumerWidget {
  const TripTimelineCard({super.key});

  static String _etaMinutes(Vehicle v, LatLng loc) {
    final distance = GeoUtils.haversineMeters(
      loc.latitude,
      loc.longitude,
      v.latitude,
      v.longitude,
    );
    final minutes = ((distance / 1000) / (v.speed.clamp(15, 70) / 60))
        .round()
        .clamp(1, 99);
    return '$minutes';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final favs = ref.watch(favoritesProvider);
    final delay = ref.watch(homeDelayPredictionProvider).valueOrNull;
    final vehicles = ref.watch(vehiclesStreamProvider).valueOrNull ?? const [];
    final loc = ref.watch(userLocationProvider).valueOrNull;

    Vehicle? nearest;
    if (loc != null && vehicles.isNotEmpty) {
      var best = vehicles.first;
      var bestD = GeoUtils.haversineMeters(
        loc.latitude,
        loc.longitude,
        best.latitude,
        best.longitude,
      );
      for (final v in vehicles.skip(1)) {
        final d = GeoUtils.haversineMeters(
          loc.latitude,
          loc.longitude,
          v.latitude,
          v.longitude,
        );
        if (d < bestD) {
          bestD = d;
          best = v;
        }
      }
      nearest = best;
    }

    final fav = favs.isNotEmpty ? favs.first : null;
    final score = computeComfortScore(nearest, delay: delay);
    final label = comfortLabel(score);

    String headline;
    if (nearest != null && loc != null) {
      final eta = _etaMinutes(nearest, loc);
      headline =
          'Nearest ${nearest.transportType.label.toLowerCase()} is about $eta min away.';
    } else if (fav != null) {
      headline =
          'Saved “${fav.label ?? fav.origin} → ${fav.destination}” — open the planner or map to match vehicles.';
    } else {
      headline =
          'Add a favorite route or open the live map to see the next best step for your commute.';
    }

    return PremiumCard(
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Trip pulse',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Comfort $score · $label',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            headline,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.3),
          ),
          if (delay != null) ...[
            const SizedBox(height: 8),
            Text(
              delay.recommendation,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class OneTapCommuteBar extends ConsumerWidget {
  const OneTapCommuteBar({super.key});

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref, {
    required String hiveKey,
    required String title,
  }) async {
    final favs = ref.read(favoritesProvider);
    if (favs.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Save a favorite route from the planner first.'),
          ),
        );
      }
      return;
    }
    final current =
        LocalStorageService.instance.settings.get(hiveKey) as String?;
    final picked = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  title,
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              for (final f in favs)
                ListTile(
                  leading: Icon(
                    current == f.id
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                  ),
                  title: Text(f.label ?? '${f.origin} → ${f.destination}'),
                  onTap: () => Navigator.pop(ctx, f.id),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null) return;
    await LocalStorageService.instance.write(
      AppConstants.boxSettings,
      hiveKey,
      picked,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final box = LocalStorageService.instance.settings;
    final am = box.get(AppConstants.keyCommuteAmFavoriteId) as String?;
    final pm = box.get(AppConstants.keyCommutePmFavoriteId) as String?;

    return PremiumCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'One-tap commute',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Link a saved favorite to morning and evening shortcuts.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ActionChip(
                avatar: const Icon(Icons.wb_sunny_outlined, size: 18),
                label: Text(am == null ? 'Morning' : 'Morning ✓'),
                onPressed: () => _pick(
                  context,
                  ref,
                  hiveKey: AppConstants.keyCommuteAmFavoriteId,
                  title: 'Morning commute favorite',
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.nights_stay_outlined, size: 18),
                label: Text(pm == null ? 'Evening' : 'Evening ✓'),
                onPressed: () => _pick(
                  context,
                  ref,
                  hiveKey: AppConstants.keyCommutePmFavoriteId,
                  title: 'Evening commute favorite',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Wallet balance strip + last-sync line for list footers.
class DemoWalletStrip extends StatelessWidget {
  const DemoWalletStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bal = DemoWalletService.balanceZar();
    return PremiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      radius: 18,
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Travel wallet',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Available ${NumberFormat.currency(symbol: 'R', decimalDigits: 2).format(bal)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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

class LastSyncFooter extends StatelessWidget {
  const LastSyncFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<Box>(
      valueListenable: Hive.box(AppConstants.boxSettings).listenable(
        keys: const [AppConstants.keyLastDataSyncIso],
      ),
      builder: (context, box, _) {
        final raw = box.get(AppConstants.keyLastDataSyncIso);
        final dt =
            raw is String ? DateTime.tryParse(raw) : DataFreshnessService.lastSync();
        final text = dt == null
            ? 'Last synced: not yet (pull to refresh)'
            : 'Last synced: ${DateFormat.yMMMd().add_jm().format(dt.toLocal())}';
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        );
      },
    );
  }
}
