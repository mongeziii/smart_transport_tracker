import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import '../features/aaci/screens/commute_history_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/alerts/alerts_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/main_shell.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/onboarding/splash_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/settings_screen.dart';
import '../screens/routes/route_planner_screen.dart';
import '../screens/tickets/qr_scanner_screen.dart';
import '../screens/tickets/ticket_detail_screen.dart';
import '../screens/tracking/live_tracking_screen.dart';
import '../screens/tracking/voice_assistant_screen.dart';

/// Application route definitions, including redirects for auth.
class AppRouter {
  AppRouter._();

  static GoRouter build(WidgetRef ref) {
    return GoRouter(
      initialLocation: '/splash',
      debugLogDiagnostics: false,
      redirect: (context, state) {
        final auth = ref.read(authProvider);
        final settings = ref.read(settingsProvider);
        final loc = state.matchedLocation;
        final loggedIn = auth.isAuthenticated;

        const publicRoutes = [
          '/splash',
          '/onboarding',
          '/login',
          '/register',
          '/forgot-password',
        ];

        if (loc == '/splash') return null;

        if (!settings.onboardingComplete && loc != '/onboarding') {
          return '/onboarding';
        }
        if (!loggedIn && !publicRoutes.contains(loc)) {
          return '/login';
        }
        if (loggedIn && publicRoutes.contains(loc) && loc != '/splash') {
          return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, __) => const SplashScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (_, __) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (_, __) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (_, __) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (_, __) => const MainShell(),
          routes: [
            GoRoute(
              path: 'planner',
              builder: (_, __) => const RoutePlannerScreen(),
            ),
            GoRoute(
              path: 'tracking',
              builder: (_, __) => const LiveTrackingScreen(),
            ),
            GoRoute(
              path: 'alerts',
              builder: (_, __) => const AlertsScreen(),
            ),
            GoRoute(
              path: 'voice',
              builder: (_, __) => const VoiceAssistantScreen(),
            ),
            GoRoute(
              path: 'profile',
              builder: (_, __) => const ProfileScreen(),
            ),
            GoRoute(
              path: 'settings',
              builder: (_, __) => const SettingsScreen(),
            ),
            GoRoute(
              path: 'admin',
              builder: (_, __) => const AdminDashboardScreen(),
            ),
            GoRoute(
              path: 'scanner',
              builder: (_, __) => const QrScannerScreen(),
            ),
            GoRoute(
              path: 'ticket/:id',
              builder: (context, state) => TicketDetailScreen(
                ticketId: state.pathParameters['id'] ?? '',
              ),
            ),
            GoRoute(
              path: 'insights',
              builder: (_, __) => const CommuteHistoryScreen(),
            ),
          ],
        ),
      ],
      errorBuilder: (_, state) => Scaffold(
        body: Center(child: Text('Route not found: ${state.matchedLocation}')),
      ),
    );
  }
}
