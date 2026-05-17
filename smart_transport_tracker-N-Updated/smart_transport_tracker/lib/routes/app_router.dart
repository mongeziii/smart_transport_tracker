import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../chatbot/chatbot.dart';
import '../core/navigation/app_navigation.dart';
import '../models/transport_models.dart';
import '../providers/app_providers.dart';
import '../screens/admin/admin_shell.dart';
import '../screens/alerts/alerts_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/legal_agreement_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/main_shell.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/onboarding/splash_screen.dart';
import '../screens/payment/booking_confirmation_screen.dart';
import '../screens/payment/booking_deep_link_screen.dart';
import '../screens/payment/payment_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/settings/offline_queue_screen.dart';
import '../screens/settings/privacy_transparency_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/routes/route_planner_screen.dart';
import '../screens/tickets/tickets_screen.dart';
import '../screens/tracking/live_tracking_screen.dart';
import '../screens/voice/voice_assistant_screen.dart';

/// Used for shake-to-SOS when no local [BuildContext] is available.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

// -----------------------------------------------------------------------------
// goRouterProvider — navigation shell
// -----------------------------------------------------------------------------
// 1) [MainShell] (`/home`) hosts four tabs in a [PageView] with keep-alive (see
//    `lib/screens/home/main_shell.dart`): Home, LiveTracking, Tickets, Alerts.
//    Child routes (planner, payment, …) stack on top of that shell.
//
// 2) Redirect rules (evaluated on navigation and when [refreshListenable]
//    ticks):
//    - Onboarding not complete → `/onboarding?redirect=…` (preserves deep link)
//    - Onboarding complete but legal agreement not current → `/legal-agreement`
//    - Not logged in (and not a public route) → `/login?redirect=…`
//    - Non-admin opening `/admin` or `/home/admin` → `/home` (see [AppUser.isAdmin])
//    - Logged-in user on auth screens → follow safe `redirect` or `/home`
//
// 3) [ProviderScope] wraps the app in `main.dart`. This provider keeps a
//    **single** [GoRouter] instance: [ref.listen] on auth/settings bumps
//    [refresh] so redirects re-run **without** disposing/recreating the router
//    every frame. Do **not** `ref.watch(goRouterProvider)` for unrelated UI
//    rebuilds — use `ref.read(goRouterProvider)` in the root app widget.
// -----------------------------------------------------------------------------
final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<AuthState>(authProvider, (_, __) => refresh.value++);
  ref.listen<SettingsState>(settingsProvider, (_, __) => refresh.value++);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    debugLogDiagnostics: false,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final settings = ref.read(settingsProvider);
      final loc = state.matchedLocation;
      final uri = state.uri;
      final loggedIn = auth.isAuthenticated;

      const publicRoutes = <String>{
        '/splash',
        '/onboarding',
        '/legal-agreement',
        '/login',
        '/register',
        '/forgot-password',
      };

      if (loc == '/splash') return null;

      if (!settings.onboardingComplete) {
        if (loc == '/onboarding') return null;
        final pending = AppNavigation.pendingDeepLink(state);
        if (pending.isEmpty) return '/onboarding';
        return '/onboarding${AppNavigation.redirectQuery(pending)}';
      }

      if (!settings.isLegalAgreementCurrent) {
        if (loc == '/legal-agreement') return null;
        final pending = AppNavigation.pendingDeepLink(state);
        if (pending.isEmpty) return '/legal-agreement';
        return '/legal-agreement${AppNavigation.redirectQuery(pending)}';
      }

      if (!loggedIn && loc == '/legal-agreement') {
        return '/login';
      }

      if (loggedIn && loc == '/legal-agreement') {
        return AppNavigation.postAuthLocation(
          user: auth.user,
          redirectTarget: null,
        );
      }

      if (!loggedIn && !publicRoutes.contains(loc)) {
        final pending = AppNavigation.pendingDeepLink(state);
        if (pending.isEmpty) return '/login';
        return '/login${AppNavigation.redirectQuery(pending)}';
      }

      // 4. Admin route guard (after auth / onboarding / legal)
      final user = auth.user;
      if (loggedIn) {
        final isAdminRoute =
            loc == '/admin' || loc.startsWith('/admin/');
        final userRole = user?.role;
        if (isAdminRoute && userRole != 'admin' && user?.isAdmin != true) {
          return '/home';
        }
        if (loc.startsWith('/home/admin')) {
          if (userRole != 'admin' && user?.isAdmin != true) return '/home';
          return '/admin';
        }
      }

      if (loggedIn && publicRoutes.contains(loc) && loc != '/splash') {
        final target = AppNavigation.redirectFromUri(uri);
        return AppNavigation.postAuthLocation(
          user: user,
          redirectTarget: target,
        );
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
        path: '/legal-agreement',
        builder: (_, __) => const LegalAgreementScreen(),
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
        path: '/admin',
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'];
          final idx = adminTabIndexFromQuery(tab);
          return AdminShell(initialTabIndex: idx);
        },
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
               path: 'assistant',
             builder: (_, __) => const ChatbotScreen(),
           ),
          GoRoute(
            path: 'payment',
            builder: (context, state) {
              final trip = state.extra as PaymentTripContext?;
              if (trip == null) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Payment')),
                  body: const Center(child: Text('No trip selected')),
                );
              }
              return PaymentScreen(trip: trip);
            },
          ),
          GoRoute(
            path: 'booking-confirmation',
            builder: (context, state) {
              final ticket = state.extra as Ticket?;
              if (ticket == null) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Booking')),
                  body: const Center(child: Text('No booking data')),
                );
              }
              return BookingConfirmationScreen(ticket: ticket);
            },
          ),
          GoRoute(
            path: 'booking/:id',
            builder: (context, state) {
              final bookingRef = state.pathParameters['id']!;
              return BookingDeepLinkScreen(bookingRef: bookingRef);
            },
          ),
          GoRoute(
            path: 'history',
            builder: (_, __) => const TicketsScreen(),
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
            path: 'privacy',
            builder: (_, __) => const PrivacyTransparencyScreen(),
          ),
          GoRoute(
            path: 'offline-queue',
            builder: (_, __) => const OfflineQueueScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(child: Text('Route not found: ${state.matchedLocation}')),
    ),
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });

  return router;
});
