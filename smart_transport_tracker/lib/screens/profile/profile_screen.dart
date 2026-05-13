import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_providers.dart';
import '../../theme/app_colors.dart';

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
            // Hero card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(24),
              ),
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
            Card(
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
                  const Divider(height: 1),
                  _Tile(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Admin dashboard',
                    onTap: () => context.push('/home/admin'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Card(
              color: AppColors.danger.withValues(alpha: 0.08),
              child: ListTile(
                leading: const Icon(Icons.logout_rounded,
                    color: AppColors.danger),
                title: const Text(
                  'Sign out',
                  style: TextStyle(
                    color: AppColors.danger,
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
