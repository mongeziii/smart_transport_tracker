import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import 'tabs/admin_alerts_tab.dart';
import 'tabs/admin_dashboard_settings_tab.dart';
import 'tabs/admin_fleet_tab.dart';
import 'tabs/admin_reports_tab.dart';
import 'tabs/admin_tickets_tab.dart';

/// Maps `/admin?tab=` query to tab index (0–4).
int adminTabIndexFromQuery(String? tab) {
  switch (tab?.toLowerCase().trim()) {
    case 'tickets':
      return 1;
    case 'alerts':
      return 2;
    case 'reports':
      return 3;
    case 'settings':
      return 4;
    case 'fleet':
    default:
      return 0;
  }
}

/// Operator console: fleet, commerce, safety, analytics, and preferences.
class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabLabels = [
    'Fleet',
    'Tickets',
    'Alerts',
    'Reports',
    'Settings',
  ];

  static const _tabs = <Widget>[
    AdminFleetTab(),
    AdminTicketsTab(),
    AdminAlertsTab(),
    AdminReportsTab(),
    AdminDashboardSettingsTab(),
  ];

  @override
  void initState() {
    super.initState();
    final idx = widget.initialTabIndex.clamp(0, _tabs.length - 1);
    _tabController = TabController(length: _tabs.length, vsync: this, initialIndex: idx);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemeColors.bgPage,
      appBar: AppBar(
        backgroundColor: AppThemeColors.navyPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          tooltip: 'Commuter home',
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => context.go('/home'),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: () async {
              await ref.read(authProvider.notifier).signOut();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 2,
          labelColor: Colors.white,
          unselectedLabelColor: AppThemeColors.navyMuted,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          tabs: [for (final l in _tabLabels) Tab(text: l)],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs,
      ),
    );
  }
}
