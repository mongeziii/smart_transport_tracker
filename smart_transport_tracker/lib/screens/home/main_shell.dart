import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/premium_bottom_nav.dart';
import '../alerts/alerts_screen.dart';
import '../tickets/tickets_screen.dart';
import '../tracking/live_tracking_screen.dart';
import 'home_screen.dart';

/// Bottom-nav shell that hosts the four primary destinations.
/// Uses a [PageView] with [AutomaticKeepAliveClientMixin] so each tab keeps
/// its scroll / map state while supporting horizontal swipe between tabs.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const _pages = <Widget>[
    HomeScreen(),
    LiveTrackingScreen(embedded: true),
    TicketsScreen(),
    AlertsScreen(embedded: true),
  ];

  late final PageController _pageController;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabSelected(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
    _pageController.animateToPage(
      i,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        children: [
          for (final p in _pages) _KeepAliveTab(child: p),
        ],
      ),
      bottomNavigationBar: PremiumBottomNav(
        currentIndex: _index,
        onDestinationSelected: _onTabSelected,
      ),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  const _KeepAliveTab({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }

  @override
  bool get wantKeepAlive => true;
}
