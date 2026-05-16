import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/common_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            GradientCard(
              radius: 22,
              gradient: AppColors.cardGradient,
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      user?.initials ?? 'R',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Rider',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'guest@local',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.workspace_premium_rounded,
                                  color: Colors.white, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                '${user?.loyaltyPoints ?? 0} points',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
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
            ),

            const _LoyaltyCard(),

            Consumer(
              builder: (context, ref, _) {
                final profileUser = ref.watch(authProvider).user;
                if (profileUser?.role != 'admin' && profileUser?.isAdmin != true) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 18),
                    PremiumCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAEEDA),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings_outlined,
                            color: Color(0xFF854F0B),
                            size: 20,
                          ),
                        ),
                        title: const Text(
                          'Admin dashboard',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: const Text(
                          'Fleet, tickets, alerts',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF888888),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFFC0C0C8),
                        ),
                        onTap: () => context.push('/admin'),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 22),
            Text('Achievements',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Row(
              children: [
                _Badge(
                  icon: Icons.local_taxi_rounded,
                  label: 'First trip',
                  earned: (user?.loyaltyPoints ?? 0) >= 10,
                  color: AppColors.primary,
                ),
                _Badge(
                  icon: Icons.star_rounded,
                  label: 'Reviewer',
                  earned: (user?.loyaltyPoints ?? 0) >= 50,
                  color: AppColors.tertiary,
                ),
                _Badge(
                  icon: Icons.eco_rounded,
                  label: 'Eco rider',
                  earned: (user?.loyaltyPoints ?? 0) >= 100,
                  color: AppColors.success,
                ),
              ],
            ),

            const SizedBox(height: 22),
            PremiumCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.alt_route_rounded,
                    title: 'My routes',
                    onTap: () => context.push('/home/planner'),
                  ),
                  const Divider(height: 1),
                  _Tile(
                    icon: Icons.confirmation_number_rounded,
                    title: 'My tickets',
                    onTap: () {
                      Navigator.of(context).maybePop();
                    },
                  ),
                  const Divider(height: 1),
                  _Tile(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    onTap: () => context.push('/home/settings'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            PremiumCard(
              showBorder: true,
              child: ListTile(
                leading: const Icon(Icons.logout_rounded,
                    color: AppThemeColors.errorText),
                title: Text(
                  'Sign out',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppThemeColors.errorText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () async {
                  await ref.read(authProvider.notifier).signOut();
                  if (!context.mounted) return;
                  context.go('/login');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.earned,
    required this.color,
  });

  final IconData icon;
  final String label;
  final bool earned;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: earned
              ? color.withValues(alpha: 0.12)
              : theme.dividerColor.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: earned ? color : theme.colorScheme.onSurfaceVariant,
                size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: earned ? color : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoyaltyCard extends ConsumerWidget {
  const _LoyaltyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final points = user?.loyaltyPoints ?? 0;

    final String tier;
    final int nextTarget;
    final Color tColor;
    final Color tBg;

    if (points >= 1500) {
      tier = 'Gold';
      nextTarget = 1500;
      tColor = const Color(0xFF854F0B);
      tBg = const Color(0xFFFAEEDA);
    } else if (points >= 500) {
      tier = 'Silver';
      nextTarget = 1500;
      tColor = const Color(0xFF5F5E5A);
      tBg = const Color(0xFFF1EFE8);
    } else {
      tier = 'Bronze';
      nextTarget = 500;
      tColor = const Color(0xFF993C1D);
      tBg = const Color(0xFFFAECE7);
    }

    final progress =
        tier == 'Gold' ? 1.0 : (points / nextTarget).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppThemeColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 14, color: tColor),
                    const SizedBox(width: 4),
                    Text(
                      tier,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: tColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '$points pts',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppThemeColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppThemeColors.borderLight,
              valueColor: AlwaysStoppedAnimation<Color>(tColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tier == 'Gold'
                ? 'Maximum tier reached'
                : '${nextTarget - points} pts to '
                    '${tier == 'Bronze' ? 'Silver' : 'Gold'}',
            style: const TextStyle(
              fontSize: 11,
              color: AppThemeColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
