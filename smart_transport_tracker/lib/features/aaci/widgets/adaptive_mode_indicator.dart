import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/adaptive_mode.dart';
import '../providers/aaci_providers.dart';

/// Compact chip shown in the home screen header when the app is NOT in
/// [AdaptiveMode.normal]. Hidden entirely during normal operation.
class AdaptiveModeIndicator extends ConsumerWidget {
  const AdaptiveModeIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(adaptiveModeProvider);
    if (mode == AdaptiveMode.normal) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Tooltip(
      message: '${mode.label} mode is active',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              mode.icon,
              size: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              mode.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
