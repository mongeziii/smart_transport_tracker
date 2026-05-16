import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/vehicle.dart';
import '../providers/data_providers.dart';

/// Quick trip-style preview before jumping to the live map.
Future<void> showVehiclePreviewSheet(
  BuildContext routerContext,
  WidgetRef ref,
  Vehicle vehicle,
) {
  return showModalBottomSheet<void>(
    context: routerContext,
    showDragHandle: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Vehicle',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                vehicle.routeName ?? vehicle.transportType.label,
                style: theme.textTheme.bodyLarge,
              ),
              Text(
                '${vehicle.plateNumber} · ${vehicle.driverName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ref.read(selectedFavoriteIdProvider.notifier).state = null;
                  ref.read(selectedVehicleIdProvider.notifier).state =
                      vehicle.id;
                  if (routerContext.mounted) {
                    routerContext.go('/home/tracking');
                  }
                },
                icon: const Icon(Icons.map_rounded),
                label: const Text('Highlight on map'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
