import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';
import '../core/utils/app_logger.dart';

/// Thin wrapper around `Supabase.initialize` with safe fallbacks
/// for demo mode so the app continues to run when no project is
/// configured.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;
  bool _online = false;

  bool get isInitialized => _initialized;
  bool get isOnline => _online;

  /// True when `.env` requests demo data or the demo Supabase URL is in use.
  bool get isDemoMode => EnvConfig.isDemoMode;

  SupabaseClient? get clientOrNull =>
      _online ? Supabase.instance.client : null;

  Future<void> init() async {
    if (_initialized) return;
    try {
      if (EnvConfig.isDemoMode) {
        AppLogger.i('Supabase running in demo mode (no real backend).');
        _initialized = true;
        _online = false;
        return;
      }
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        anonKey: EnvConfig.supabaseAnonKey,
        debug: false,
      );
      _online = true;
      AppLogger.i('Supabase initialized.');
    } catch (e, st) {
      AppLogger.e('Supabase init failed; falling back to demo mode.', e, st);
      _online = false;
    } finally {
      _initialized = true;
    }
  }
}
