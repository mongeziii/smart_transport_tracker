import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../features/aaci/providers/aaci_providers.dart';
import '../../providers/app_providers.dart';
import '../../services/local_storage_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _Section(title: 'Appearance', children: [
            ListTile(
              leading: const Icon(Icons.brightness_6_outlined),
              title: const Text('Theme'),
              subtitle: Text(switch (settings.themeMode) {
                ThemeMode.system => 'Match system',
                ThemeMode.light => 'Light',
                ThemeMode.dark => 'Dark',
              }),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final picked = await showModalBottomSheet<ThemeMode>(
                  context: context,
                  builder: (_) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.phone_android_rounded),
                        title: const Text('Match system'),
                        onTap: () =>
                            Navigator.pop(context, ThemeMode.system),
                      ),
                      ListTile(
                        leading: const Icon(Icons.light_mode_rounded),
                        title: const Text('Light'),
                        onTap: () => Navigator.pop(context, ThemeMode.light),
                      ),
                      ListTile(
                        leading: const Icon(Icons.dark_mode_rounded),
                        title: const Text('Dark'),
                        onTap: () => Navigator.pop(context, ThemeMode.dark),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                );
                if (picked != null) notifier.setThemeMode(picked);
              },
            ),
          ]),
          const SizedBox(height: 12),
          _Section(title: 'Language', children: [
            RadioListTile<String>(
              value: 'en',
              groupValue: settings.languageCode,
              title: const Text('English'),
              onChanged: (v) => notifier.setLanguage(v!),
            ),
            RadioListTile<String>(
              value: 'zu',
              groupValue: settings.languageCode,
              title: const Text('isiZulu'),
              onChanged: (v) => notifier.setLanguage(v!),
            ),
          ]),
          const SizedBox(height: 12),
          _Section(title: 'Notifications', children: [
            SwitchListTile(
              title: const Text('Push notifications'),
              subtitle: const Text('Delays, alerts and tickets'),
              value: settings.notificationsEnabled,
              onChanged: notifier.toggleNotifications,
            ),
            SwitchListTile(
              title: const Text('Voice assistant'),
              subtitle: const Text('Use voice in the app'),
              value: settings.voiceAssistantEnabled,
              onChanged: notifier.toggleVoice,
            ),
          ]),
          const SizedBox(height: 12),
          _Section(title: 'Privacy', children: [
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: const Text('Clear commute history'),
              subtitle: const Text('Remove all locally stored trip data'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear commute history?'),
                    content: const Text(
                        'All locally stored trip data and learned patterns '
                        'will be deleted. This cannot be undone.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await LocalStorageService.instance
                      .clearBox(AppConstants.boxAaciSessions);
                  ref.invalidate(commuteHistoryProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Commute history cleared.')),
                    );
                  }
                }
              },
            ),
          ]),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Smart Transport Tracker',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'v1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          child: Text(
            title.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: children),
        ),
      ],
    );
  }
}
