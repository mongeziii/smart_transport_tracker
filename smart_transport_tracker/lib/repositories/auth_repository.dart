import 'package:supabase_flutter/supabase_flutter.dart' as sb;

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
      // Demo mode: emit cached user once.
      return Stream<AppUser?>.value(cachedUser());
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

  Future<void> _cache(AppUser user) async {
    await LocalStorageService.instance.user.put(_userKey, user.toJson());
  }

  Future<void> _clearCache() async {
    await LocalStorageService.instance.user.delete(_userKey);
  }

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
      await _cache(mapped);
      return Success(mapped);
    } on sb.AuthException catch (e) {
      return FailureResult(AuthFailure(e.message));
    } catch (e, st) {
      AppLogger.e('signIn failed', e, st);
      return const FailureResult(UnknownFailure());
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
      // Best-effort profile insert.
      await client.from('users').upsert({
        'id': user.id,
        'email': email,
        'full_name': fullName,
        'phone_number': phoneNumber,
      }).select().maybeSingle();
      final mapped = _mapSupabaseUser(user).copyWith(
        fullName: fullName,
        phoneNumber: phoneNumber,
      );
      await _cache(mapped);
      return Success(mapped);
    } on sb.AuthException catch (e) {
      return FailureResult(AuthFailure(e.message));
    } catch (e, st) {
      AppLogger.e('signUp failed', e, st);
      return const FailureResult(UnknownFailure());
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
      return FailureResult(AuthFailure(e.message));
    } catch (e, st) {
      AppLogger.e('resetPassword failed', e, st);
      return const FailureResult(UnknownFailure());
    }
  }

  Future<Result<AppUser>> signInAsGuest() async {
    final user = AppUser(
      id: 'guest-${DateTime.now().millisecondsSinceEpoch}',
      email: 'guest@local',
      fullName: 'Guest Rider',
      loyaltyPoints: 0,
      createdAt: DateTime.now(),
    );
    await _cache(user);
    return Success(user);
  }

  Future<void> signOut() async {
    final client = SupabaseService.instance.clientOrNull;
    try {
      await client?.auth.signOut();
    } catch (e) {
      AppLogger.w('signOut: $e');
    }
    await _clearCache();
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
