import 'package:go_router/go_router.dart';

import '../../models/app_user.dart';

/// Query key used to return users to their intended route after
/// onboarding / login / register.
const String kRedirectQueryParam = 'redirect';

class AppNavigation {
  AppNavigation._();

  /// Builds `?redirect=...` when [path] is non-empty and safe.
  static String redirectQuery(String path) {
    final safe = sanitizeRedirect(path);
    if (safe == null || safe.isEmpty) return '';
    return '?$kRedirectQueryParam=${Uri.encodeComponent(safe)}';
  }

  /// Path to restore after auth (GoRouter matched location).
  static String pendingPath(GoRouterState state) => state.matchedLocation;

  /// Prefer nested `redirect` query, else current matched path if useful.
  static String pendingDeepLink(GoRouterState state) {
    final nested = sanitizeRedirect(state.uri.queryParameters[kRedirectQueryParam]);
    if (nested != null && nested.isNotEmpty) return nested;
    final loc = state.matchedLocation;
    if (_blockedLoopPaths.contains(loc)) return '';
    return loc;
  }

  /// Returns a safe in-app path or `null` (blocks open redirects / schemes).
  static String? sanitizeRedirect(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final decoded = Uri.decodeComponent(trimmed).trim();
    if (!decoded.startsWith('/')) return null;
    if (decoded.startsWith('//')) return null;
    final uri = Uri.tryParse(decoded);
    if (uri == null) return null;
    if (uri.hasAuthority && uri.authority.isNotEmpty) return null;
    if (uri.scheme.isNotEmpty) return null;
    final path = uri.path;
    if (!path.startsWith('/')) return null;
    if (_blockedLoopPaths.contains(path)) return null;
    if (!(path == '/home' ||
        path.startsWith('/home/') ||
        path == '/admin' ||
        path.startsWith('/admin/'))) {
      return null;
    }
    return path + (uri.hasQuery ? '?${uri.query}' : '');
  }

  static const _blockedLoopPaths = <String>{
    '/splash',
    '/onboarding',
    '/legal-agreement',
    '/login',
    '/register',
    '/forgot-password',
  };

  /// Reads [kRedirectQueryParam] from [uri] and returns a safe location.
  static String? redirectFromUri(Uri uri) {
    return sanitizeRedirect(uri.queryParameters[kRedirectQueryParam]);
  }

  /// Landing route after login, register, splash, or leaving auth screens.
  ///
  /// **Admins** open [`/admin`] unless [redirectTarget] is a deep link under
  /// `/home/...` or `/admin...` (e.g. shared ticket link).
  static String postAuthLocation({
    required AppUser? user,
    String? redirectTarget,
  }) {
    final t = sanitizeRedirect(redirectTarget);
    if (user?.isAdmin != true) {
      return t ?? '/home';
    }
    if (t != null &&
        t != '/home' &&
        (t.startsWith('/home/') || t.startsWith('/admin'))) {
      return t;
    }
    return '/admin';
  }
}
