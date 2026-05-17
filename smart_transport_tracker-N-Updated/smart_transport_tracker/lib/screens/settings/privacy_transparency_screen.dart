import 'package:flutter/material.dart';

import '../../widgets/common/common_widgets.dart';

/// Plain-language summary of local data use (not legal advice).
class PrivacyTransparencyScreen extends StatelessWidget {
  const PrivacyTransparencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & data')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'What stays on your phone',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Favorites, cached routes, tickets, theme, and language preferences are stored locally (Hive) so the app works offline. A small queue can hold writes that could not reach the server yet.',
          ),
          const SizedBox(height: 20),
          Text(
            'What goes to the cloud',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'When you are signed in and online, trip purchases, profile fields you edit, and fleet data sync through Supabase using your session. Location is used on-device for maps and optional SOS messages when you explicitly start them.',
          ),
          const SizedBox(height: 20),
          Text(
            'Voice assistant',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Speech is processed by the platform speech engine on your device. Phrases you say are not uploaded by this screen; emergency phrases can trigger a dialer or SOS sheet only after you confirm in a dialog.',
          ),
          const SizedBox(height: 20),
          Text(
            'Travel wallet',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your travel wallet balance is stored on this device for quick fare payments. '
            'It is separate from your bank account and syncs with your ticket purchases.',
          ),
          const SizedBox(height: 24),
          PremiumCard(
            padding: const EdgeInsets.all(16),
            radius: 18,
            child: Text(
              'You can clear local data by signing out and reinstalling the app, or by clearing app storage in Android/iOS system settings.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
