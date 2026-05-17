import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/env_config.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/connectivity_providers.dart';
import '../../../widgets/common/common_widgets.dart';

/// Operator preferences and read-only environment flags.
class AdminDashboardSettingsTab extends ConsumerWidget {
  const AdminDashboardSettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final online = ref.watch(deviceOnlineProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Console settings',
          style: theme.textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        PremiumCard(
          padding: const EdgeInsets.all(4),
          radius: 16,
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Voice assistant'),
                subtitle: const Text('Matches commuter app preference'),
                value: settings.voiceAssistantEnabled,
                onChanged: notifier.toggleVoice,
              ),
              SwitchListTile(
                title: const Text('Push-style notifications'),
                subtitle: const Text('Local notification preference'),
                value: settings.notificationsEnabled,
                onChanged: notifier.toggleNotifications,
              ),
              SwitchListTile(
                title: const Text('Shake SOS'),
                subtitle: const Text('Gesture detection for panic'),
                value: settings.shakeSosEnabled,
                onChanged: notifier.setShakeSosEnabled,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Environment (read-only)',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        PremiumCard(
          padding: const EdgeInsets.all(16),
          radius: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _EnvRow('Cloud backend', EnvConfig.isDemoMode ? 'Offline' : 'Connected'),
              _EnvRow('Offline mode support', EnvConfig.offlineModeEnabled ? 'On' : 'Off'),
              _EnvRow('Voice (env default)', EnvConfig.voiceAssistantEnabled ? 'On' : 'Off'),
              _EnvRow('Device online', online ? 'Yes' : 'No'),
              const SizedBox(height: 8),
              Text(
                'Supabase keys come from `.env` and release config; '
                'they are not overridden from this screen.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EnvRow extends StatelessWidget {
  const _EnvRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            value,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
