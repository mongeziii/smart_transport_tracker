import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/navigation/app_navigation.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';

/// Legal gate after onboarding. Accept is always visible (no scroll-to-end).
class LegalAgreementScreen extends ConsumerStatefulWidget {
  const LegalAgreementScreen({super.key});

  @override
  ConsumerState<LegalAgreementScreen> createState() =>
      _LegalAgreementScreenState();
}

class _LegalAgreementScreenState extends ConsumerState<LegalAgreementScreen> {
  bool _busy = false;

  Future<void> _acceptAndContinue() async {
    if (_busy) return;
    setState(() => _busy = true);
    await ref.read(settingsProvider.notifier).completeLegalAgreement();
    if (!mounted) return;
    setState(() => _busy = false);

    final auth = ref.read(authProvider);
    if (auth.isAuthenticated) {
      final target = AppNavigation.redirectFromUri(GoRouterState.of(context).uri);
      context.go(
        AppNavigation.postAuthLocation(
          user: auth.user,
          redirectTarget: target,
        ),
      );
      return;
    }

    final target = AppNavigation.redirectFromUri(GoRouterState.of(context).uri);
    if (target != null) {
      context.go('/login${AppNavigation.redirectQuery(target)}');
    } else {
      context.go('/login');
    }
  }

  void _showFullTerms() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: const [
            _LegalSectionCard(
              title: 'Terms of service',
              body:
                  'By using Smart Transport you agree to follow applicable transport and safety rules, '
                  'respect operators and other passengers, and use features responsibly. '
                  'We may update these terms; continued use after notice constitutes acceptance '
                  'unless we require a new legal acceptance in the app.',
            ),
            _LegalSectionCard(
              title: 'Privacy policy',
              body:
                  'We process account details, trip history, tickets, and device settings to provide the service. '
                  'Data may sync with our cloud backend when you are online. '
                  'See Settings → Privacy & data for a full summary of what is stored locally and remotely.',
            ),
            _LegalSectionCard(
              title: 'Location use',
              body:
                  'GPS is used to show nearby vehicles, plan routes, recenter the map, and support optional '
                  'safety features you enable. You may deny location permission; some features will be limited.',
            ),
            _LegalSectionCard(
              title: 'SOS disclaimer',
              body:
                  'Shake-to-SOS, voice emergency phrases, and related tools are aids only. '
                  'They do not replace official emergency services (e.g. 10111). '
                  'You are responsible for confirming actions before placing calls or sharing location.',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeColors.bgPage,
      body: Column(
        children: [
          _LegalHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: [
                const _LegalSectionCard(
                  title: 'Terms of service',
                  body:
                      'Smart Transport helps you plan trips, track vehicles, and manage bookings. '
                      'Use the app lawfully and do not misuse operator or passenger data.',
                ),
                _LegalSectionCard(
                  title: 'Privacy policy',
                  body:
                      'We collect account email, trip and ticket data, and optional location when you use map features. '
                      'Preferences and cached routes may be stored on your device for offline use.',
                ),
                _LegalSectionCard(
                  title: 'Location use',
                  body:
                      'Location permission lets the app show where you are on the map, find nearby transport, '
                      'and improve route planning. You can change this anytime in system settings.',
                ),
                _LegalSectionCard(
                  title: 'SOS disclaimer',
                  body:
                      'Emergency shortcuts are not guaranteed to work in all network conditions. '
                      'Always contact official emergency services in a real emergency.',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Agreement version ${AppConstants.legalAgreementCurrentVersion}. '
                    'We record acceptance time on this device.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppThemeColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ColoredBox(
            color: AppThemeColors.bgCard,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(height: 1, color: AppThemeColors.borderLight),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppThemeColors.navyPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          onPressed: _busy ? null : _acceptAndContinue,
                          child: _busy
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Accept and continue',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: _showFullTerms,
                        child: const Text(
                          'View full terms and privacy policy',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppThemeColors.textSecondary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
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

class _LegalHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppThemeColors.navyPrimary,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 24,
        20,
        24,
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppThemeColors.navyMid,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.directions_bus_filled_rounded,
              color: Color(0xFF85B7EB),
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Smart Transport',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Terms, Privacy & Safety',
            style: TextStyle(
              fontSize: 13,
              color: AppThemeColors.navyMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  const _LegalSectionCard({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: AppThemeColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppThemeColors.borderLight,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppThemeColors.textPrimary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text(
              body,
              style: const TextStyle(
                fontSize: 13,
                color: AppThemeColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
