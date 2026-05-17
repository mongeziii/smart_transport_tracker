import 'dart:async';
import 'dart:io' show SocketException;

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../config/env_config.dart';
import '../core/errors/failures.dart';
import '../core/utils/app_logger.dart';
import '../core/utils/result.dart';
import '../models/app_user.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  static const _userKey = 'current_user';

  /// Stream of auth state changes; emits `null` when signed out.
  Stream<AppUser?> authChanges() {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      return Stream<AppUser?>.value(_restoreableCachedUser());
    }
    return client.auth.onAuthStateChange.map((event) {
      final user = event.session?.user;
      if (user == null) return null;
      return _mapSupabaseUser(user);
    });
  }

  AppUser? cachedUser() {
    final raw = LocalStorageService.instance.user.get(_userKey);
    if (raw is Map) {
      try {
        return AppUser.fromJson(Map<String, dynamic>.from(raw));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Cached profile safe to restore (never a stale local guest).
  AppUser? _restoreableCachedUser() {
    final cached = cachedUser();
    if (cached == null || cached.isGuest) return null;
    return cached;
  }

  Future<void> _cache(AppUser user) async {
    if (user.isGuest) return;
    await LocalStorageService.instance.user.put(_userKey, user.toJson());
  }

  Future<void> _clearCache() async {
    await LocalStorageService.instance.user.clear();
  }

  Future<void> clearCachedUser() => _clearCache();

  /// Clears per-user ticket and favorite Hive payloads.
  Future<void> clearUserHiveData(String? userId) async {
    final storage = LocalStorageService.instance;
    if (userId != null && userId.isNotEmpty) {
      await storage.tickets.delete('user_$userId');
      await storage.favorites.delete('user_$userId');
      return;
    }
    await storage.tickets.clear();
    await storage.favorites.clear();
  }

  static const _sessionInitTimeout = Duration(seconds: 10);
  static const _refreshTimeout = Duration(seconds: 8);

  /// Validates Supabase session, refreshes if needed, restores or fetches profile.
  Future<AppUser?> initializeFromSession() async {
    try {
      return await _initializeFromSessionCore().timeout(
        _sessionInitTimeout,
        onTimeout: () => _initializeFromSessionTimeoutFallback(),
      );
    } on TimeoutException {
      return _initializeFromSessionTimeoutFallback();
    }
  }

  Future<AppUser?> _initializeFromSessionCore() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      final cached = cachedUser();
      if (cached?.isGuest == true) {
        await _clearCache();
        return null;
      }
      if (EnvConfig.isDemoMode && cached != null) {
        return cached;
      }
      await _clearCache();
      return null;
    }

    try {
      var session = client.auth.currentSession;
      if (session == null) {
        await _clearCache();
        return null;
      }

      if (_isExpired(session)) {
        try {
          final refreshed = await client.auth
              .refreshSession()
              .timeout(_refreshTimeout);
          session = refreshed.session ?? client.auth.currentSession;
          if (session == null || _isExpired(session)) {
            await _signOutAndClear(client);
            return null;
          }
        } catch (_) {
          await _signOutAndClear(client);
          return null;
        }
      } else if (_expiresSoon(session)) {
        try {
          final refreshed = await client.auth
              .refreshSession()
              .timeout(_refreshTimeout);
          session = refreshed.session ?? session;
        } catch (e) {
          AppLogger.w('Proactive session refresh failed: $e');
        }
      }

      final authUser = client.auth.currentUser;
      if (authUser == null) {
        await _signOutAndClear(client);
        return null;
      }

      final cached = _restoreableCachedUser();
      if (cached != null && cached.id == authUser.id) {
        final enriched = await _enrichFromUsersTable(client, cached);
        await _cache(enriched);
        return enriched;
      }

      final liveUser = _mapSupabaseUser(authUser);
      final enriched = await _enrichFromUsersTable(client, liveUser);
      await _cache(enriched);
      return enriched;
    } catch (e, st) {
      AppLogger.e('initializeFromSession failed', e, st);
      await _signOutAndClear(client);
      return null;
    }
  }

  /// Offline-safe fallback when session validation cannot finish in time.
  Future<AppUser?> _initializeFromSessionTimeoutFallback() async {
    AppLogger.w('initializeFromSession timed out; using cached profile if valid');
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      return _restoreableCachedUser();
    }
    final session = client.auth.currentSession;
    final cached = _restoreableCachedUser();
    final authUser = client.auth.currentUser;
    if (session != null &&
        authUser != null &&
        cached != null &&
        cached.id == authUser.id &&
        !_isExpired(session)) {
      return cached;
    }
    await _signOutAndClear(client);
    return null;
  }

  Future<void> _signOutAndClear(sb.SupabaseClient client) async {
    try {
      await client.auth.signOut();
    } catch (e) {
      AppLogger.w('signOut during session clear: $e');
    }
    await _clearCache();
  }

  Future<AppUser?> fetchUserProfile(String userId) async {
    final client = SupabaseService.instance.clientOrNull;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null || authUser.id != userId) {
      return null;
    }
    final base = _mapSupabaseUser(authUser);
    final enriched = await _enrichFromUsersTable(client, base);
    await _cache(enriched);
    return enriched;
  }

  bool _isExpired(sb.Session session) {
    final expiresAt = session.expiresAt;
    if (expiresAt == null) return false;
    final expiry = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
    return !expiry.isAfter(DateTime.now());
  }

  bool _expiresSoon(sb.Session session) {
    final expiresAt = session.expiresAt;
    if (expiresAt == null) return false;
    final expiry = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
    return expiry.difference(DateTime.now()) <= const Duration(minutes: 5);
  }

  /// @deprecated Prefer [initializeFromSession].
  Future<AppUser?> restoreCachedUserIfSessionValid() =>
      initializeFromSession();

  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      // Demo: accept anything that looks like an email.
      final user = AppUser(
        id: 'demo-user',
        email: email,
        fullName: email.split('@').first,
        loyaltyPoints: 120,
        createdAt: DateTime.now(),
      );
      await _cache(user);
      return Success(user);
    }
    try {
      final res = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = res.user;
      if (user == null) return const FailureResult(AuthFailure());
      final mapped = _mapSupabaseUser(user);
      final enriched = await _enrichFromUsersTable(client, mapped);
      await _cache(enriched);
      return Success(enriched);
    } on sb.AuthException catch (e) {
      return FailureResult(_failureFromSupabaseAuth(e));
    } catch (e, st) {
      AppLogger.e('signIn failed', e, st);
      return FailureResult(_mapAuthExceptionToFailure(e));
    }
  }

  Future<Result<AppUser>> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
  }) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      final user = AppUser(
        id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
        email: email,
        fullName: fullName,
        phoneNumber: phoneNumber,
        loyaltyPoints: 0,
        createdAt: DateTime.now(),
      );
      await _cache(user);
      return Success(user);
    }
    try {
      final res = await client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          if (phoneNumber != null) 'phone_number': phoneNumber,
        },
      );
      final user = res.user;
      if (user == null) return const FailureResult(AuthFailure());
      if (res.session == null) {
        return const FailureResult(
          AuthFailure('Account exists. Please sign in to continue.'),
        );
      }
      // The database trigger creates this profile row. Keep this as a
      // non-blocking fallback because email-confirmation flows may not have
      // an authenticated session yet, so RLS can reject the client-side write.
      try {
        await client.from('users').upsert({
          'id': user.id,
          'email': email,
          'full_name': fullName,
          'phone_number': phoneNumber,
          'role': 'user',
        }).select().maybeSingle();
      } catch (e) {
        AppLogger.w('Profile upsert skipped after signUp: $e');
      }
      final mapped = _mapSupabaseUser(user).copyWith(
        fullName: fullName,
        phoneNumber: phoneNumber,
      );
      final enriched = await _enrichFromUsersTable(client, mapped);
      await _cache(enriched);
      return Success(enriched);
    } on sb.AuthException catch (e) {
      return FailureResult(_failureFromSupabaseAuth(e));
    } catch (e, st) {
      AppLogger.e('signUp failed', e, st);
      return FailureResult(_mapAuthExceptionToFailure(e));
    }
  }

  Future<Result<void>> resetPassword(String email) async {
    final client = SupabaseService.instance.clientOrNull;
    if (client == null) {
      return const Success(null);
    }
    try {
      await client.auth.resetPasswordForEmail(email);
      return const Success(null);
    } on sb.AuthException catch (e) {
      return FailureResult(_failureFromSupabaseAuth(e));
    } catch (e, st) {
      AppLogger.e('resetPassword failed', e, st);
      return FailureResult(_mapAuthExceptionToFailure(e));
    }
  }

  Future<Result<AppUser>> signInAsGuest() async {
    final client = SupabaseService.instance.clientOrNull;
    if (client != null) {
      try {
        await client.auth.signOut();
      } catch (e) {
        AppLogger.w('signInAsGuest: clearing Supabase session: $e');
      }
    }
    await _clearCache();
    final user = AppUser(
      id: 'guest-${DateTime.now().millisecondsSinceEpoch}',
      email: 'guest@local',
      fullName: 'Guest Rider',
      loyaltyPoints: 0,
      createdAt: DateTime.now(),
    );
    // Guest is in-memory only — do not persist to Hive (prevents stale guest on restart).
    return Success(user);
  }

  Future<void> signOut({String? userId}) async {
    final client = SupabaseService.instance.clientOrNull;
    try {
      await client?.auth.signOut();
    } catch (e) {
      AppLogger.w('signOut: $e');
    }
    await clearUserHiveData(userId);
    await _clearCache();
  }

  Future<AppUser> _enrichFromUsersTable(sb.SupabaseClient client, AppUser base) async {
    try {
      const cols =
          'role,full_name,phone_number,avatar_url,loyalty_points,preferred_language';
      dynamic row = await client
          .from('users')
          .select(cols)
          .eq('id', base.id)
          .maybeSingle();
      // Rare: profile keyed by auth id missing; try email (same RLS self row).
      if (row == null && base.email.trim().isNotEmpty) {
        final rows = await client
            .from('users')
            .select(cols)
            .eq('email', base.email.trim())
            .limit(1);
        if (rows.isNotEmpty) {
          row = rows.first;
        }
      }
      if (row == null) return base;
      final m = Map<String, dynamic>.from(row as Map);
      final fn = m['full_name'] as String?;
      return base.copyWith(
        role: normalizeAppRole(m['role']),
        fullName: (fn != null && fn.trim().isNotEmpty) ? fn : base.fullName,
        phoneNumber: m['phone_number'] as String? ?? base.phoneNumber,
        avatarUrl: m['avatar_url'] as String? ?? base.avatarUrl,
        loyaltyPoints: (m['loyalty_points'] as num?)?.toInt() ?? base.loyaltyPoints,
        preferredLanguage:
            m['preferred_language'] as String? ?? base.preferredLanguage,
      );
    } catch (e, st) {
      AppLogger.w('users profile fetch failed: $e');
      AppLogger.d(st);
      return base;
    }
  }

  AppUser _mapSupabaseUser(sb.User user) {
    final meta = user.userMetadata ?? const {};
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      fullName: meta['full_name'] as String?,
      phoneNumber: meta['phone_number'] as String?,
      avatarUrl: meta['avatar_url'] as String?,
      createdAt: DateTime.tryParse(user.createdAt),
    );
  }
}

/// Supabase often throws [sb.AuthException] for DNS/offline failures; map those
/// to [NetworkFailure] instead of surfacing raw HTTP client text.
Failure _failureFromSupabaseAuth(sb.AuthException e) {
  final blob = '${e.message} $e';
  if (_looksLikeTransportFailure(blob)) {
    return const NetworkFailure(
      "Can't reach the server. Check your internet connection and try again.",
    );
  }
  return AuthFailure(e.message);
}

/// Maps transport-layer errors (DNS, offline, timeouts) to [NetworkFailure].
Failure _mapAuthExceptionToFailure(Object e) {
  if (e is SocketException) {
    return const NetworkFailure(
      "Can't reach the server. Check your internet connection and try again.",
    );
  }
  if (_looksLikeTransportFailure(e.toString())) {
    return const NetworkFailure(
      "Can't reach the server. Check your internet connection and try again.",
    );
  }
  return const UnknownFailure();
}

bool _looksLikeTransportFailure(String text) {
  final t = text.toLowerCase();
  return t.contains('socketexception') ||
      t.contains('failed host lookup') ||
      t.contains('clientexception') ||
      t.contains('network is unreachable') ||
      t.contains('connection refused') ||
      t.contains('connection reset') ||
      t.contains('timed out') ||
      t.contains('timeoutexception') ||
      t.contains('host lookup') ||
      t.contains('errno = 7');
}
