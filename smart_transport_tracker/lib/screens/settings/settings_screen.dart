import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../localization/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/data_providers.dart';
import '../../repositories/tickets_repository.dart';
import '../../services/local_storage_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/common_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool _demoIncidentDrill;

  @override
  void initState() {
    super.initState();
    _demoIncidentDrill =
        LocalStorageService.instance.settings.get(AppConstants.keyDemoIncidentDrill) ==
            true;
  }

  Future<void> _setDemoDrill(bool v) async {
    await LocalStorageService.instance.write(
      AppConstants.boxSettings,
      AppConstants.keyDemoIncidentDrill,
      v,
    );
    setState(() => _demoIncidentDrill = v);
    ref.invalidate(alertsProvider);
  }

  Future<void> _setForceDemoSeed(bool enabled) async {
    await ref.read(settingsProvider.notifier).setForceDemoSeed(enabled);
    if (!mounted) return;

    if (enabled) {
      final user = ref.read(currentUserProvider);
      if (user != null) {
        await TicketsRepository.instance.seedDemoDataForUser(user.id);
        ref.invalidate(userTicketsProvider);
        ref.invalidate(favoritesProvider);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Sample tickets and favorites loaded.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _resetLegalAgreement() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset legal agreement?'),
        content: const Text(
          'You will need to accept Terms & privacy again before signing in. '
          'Use this for testing the legal gate.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    await ref.read(settingsProvider.notifier).resetLegalAgreement();
    if (!mounted) return;
    context.go('/legal-agreement');
  }

  int _offlineQueueCount() {
    final raw =
        LocalStorageService.instance.settings.get(AppConstants.keyOfflineSyncQueue);
    if (raw is! List) return 0;
    return raw.length;
  }

  String _legalStatusLine(SettingsState settings) {
    const current = AppConstants.legalAgreementCurrentVersion;
    if (!settings.legalAgreementAccepted) {
      return 'Not accepted · required version $current';
    }
    final signed = settings.legalAgreementVersion.isEmpty
        ? '—'
        : settings.legalAgreementVersion;
    final at = settings.legalAgreementAcceptedAt;
    final when = at == null
        ? 'time unknown'
        : DateFormat.yMMMd().add_jm().format(at.toLocal());
    final upToDate = settings.isLegalAgreementCurrent ? 'Up to date' : 'Out of date';
    return '$upToDate · signed v$signed on $when (app requires v$current)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final lang = settings.languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(context, 'settings', code: lang)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _Section(
            title: AppStrings.t(context, 'appearance', code: lang),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode_outlined),
                      label: Text(
                        AppStrings.t(context, 'light_mode', code: lang),
                      ),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      icon: const Icon(Icons.brightness_auto_outlined),
                      label: Text(AppStrings.t(context, 'auto', code: lang)),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode_outlined),
                      label: Text(
                        AppStrings.t(context, 'dark_mode', code: lang),
                      ),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selected) {
                    notifier.setThemeMode(selected.first);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Language',
            children: [
              ListTile(
                leading: Icon(
                  settings.languageCode == 'en'
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                ),
                title: const Text('English'),
                onTap: () => notifier.setLanguage('en'),
              ),
              ListTile(
                leading: Icon(
                  settings.languageCode == 'zu'
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                ),
                title: const Text('isiZulu'),
                onTap: () => notifier.setLanguage('zu'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Safety',
            children: [
              SwitchListTile(
                title: const Text('Shake for SOS'),
                subtitle: const Text(
                  'Shake your phone 3 times quickly to open emergency options',
                ),
                value: settings.shakeSosEnabled,
                onChanged: (v) => notifier.setShakeSosEnabled(v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Notifications',
            children: [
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
            ],
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Data & privacy',
            children: [
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy & data'),
                subtitle: const Text('What is stored locally vs in the cloud'),
                onTap: () => context.push('/home/privacy'),
              ),
              ListTile(
                leading: const Icon(Icons.cloud_sync_rounded),
                title: const Text('Offline sync queue'),
                subtitle: Text('${_offlineQueueCount()} pending item(s)'),
                onTap: () => context.push('/home/offline-queue'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.gavel_outlined,
                      size: 22,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Legal agreement',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _legalStatusLine(settings),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: const Text('Reset legal agreement'),
                subtitle: const Text(
                  'Clears acceptance and opens the Terms screen again',
                ),
                onTap: _resetLegalAgreement,
              ),
              SwitchListTile(
                title: const Text('Practice alerts'),
                subtitle: const Text(
                  'Adds sample service alerts to the alerts feed for training',
                ),
                value: _demoIncidentDrill,
                onChanged: _setDemoDrill,
              ),
              SwitchListTile(
                title: const Text('Sample ticket data'),
                subtitle: const Text(
                  'Loads example tickets and favorites when your lists are empty',
                ),
                value: settings.forceDemoSeed,
                onChanged: _setForceDemoSeed,
              ),
            ],
          ),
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
              'v${AppConstants.appVersion}',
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
        PremiumCard(
          padding: EdgeInsets.zero,
          radius: AppTokens.radiusMd,
          child: Column(children: children),
        ),
      ],
    );
  }
}
