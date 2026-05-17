import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin wrapper so the chatbot module can be used (a) inside an app
/// that already calls `Supabase.initialize`, or (b) standalone with its
/// own initialization. Always prefer `clientOrNull` to support demo
/// mode gracefully.
class ChatbotSupabaseService {
  ChatbotSupabaseService._();
  static final ChatbotSupabaseService instance = ChatbotSupabaseService._();

  bool _initialised = false;
  bool _initialiseAttempted = false;

  /// Initialise Supabase if it hasn't been already. Returns true if
  /// Supabase is usable (real backend), false if running in demo mode.
  Future<bool> initIfNeeded({
    String? url,
    String? anonKey,
  }) async {
    if (_initialiseAttempted) return _initialised;
    _initialiseAttempted = true;

    // If Supabase has already been initialised by the host app, reuse.
    try {
      // Throws StateError if not initialised.
      Supabase.instance.client;
      _initialised = true;
      return true;
    } catch (_) {
      // fall through to init
    }

    if (url == null || anonKey == null || url.contains('demo.supabase.co')) {
      _initialised = false;
      return false;
    }

    try {
      await Supabase.initialize(url: url, anonKey: anonKey);
      _initialised = true;
      return true;
    } catch (_) {
      _initialised = false;
      return false;
    }
  }

  /// Returns the current Supabase client, or null in demo mode.
  SupabaseClient? get clientOrNull {
    if (!_initialised) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Current authenticated user id, or null if anonymous.
  String? get currentUserId => clientOrNull?.auth.currentUser?.id;
}
