import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/chat_message.dart';
import '../services/supabase_service.dart';

/// Persists chat history both locally (Hive) and remotely (Supabase).
/// Local cache is the source of truth for offline support; remote is
/// best-effort and silently skipped when unavailable.
class ChatRepository {
  ChatRepository._();
  static final ChatRepository instance = ChatRepository._();

  static const _boxName = 'chatbot_chat_history';
  Box<String>? _box;

  Future<Box<String>> _ensureBox() async {
    if (_box != null && _box!.isOpen) return _box!;
    if (!Hive.isBoxOpen(_boxName)) {
      _box = await Hive.openBox<String>(_boxName);
    } else {
      _box = Hive.box<String>(_boxName);
    }
    return _box!;
  }

  /// Initialise Hive (idempotent). Call once at app start.
  static Future<void> initHive() async {
    await Hive.initFlutter();
  }

  /// Loads cached messages, ordered oldest-first.
  Future<List<ChatMessage>> loadCachedMessages() async {
    final box = await _ensureBox();
    return box.values
        .map((raw) =>
            ChatMessage.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// Persists a message locally, then attempts to mirror it remotely.
  Future<void> saveMessage(ChatMessage message) async {
    final box = await _ensureBox();
    await box.put(message.id, jsonEncode(message.toJson()));
    await _saveRemote(message);
  }

  Future<void> _saveRemote(ChatMessage message) async {
    final client = ChatbotSupabaseService.instance.clientOrNull;
    if (client == null) return;
    try {
      await client.from('chat_history').insert(message.toJson());
    } catch (_) {
      // Remote write is best-effort; ignore failures.
    }
  }

  /// Clears all locally cached messages.
  Future<void> clearLocal() async {
    final box = await _ensureBox();
    await box.clear();
  }

  /// Optionally clears the current user's remote chat history.
  Future<void> clearRemote() async {
    final client = ChatbotSupabaseService.instance.clientOrNull;
    final userId = ChatbotSupabaseService.instance.currentUserId;
    if (client == null || userId == null) return;
    try {
      await client.from('chat_history').delete().eq('user_id', userId);
    } catch (_) {
      // Best effort.
    }
  }

  /// Fetches the latest remote messages for the current user. Useful when
  /// the app has just signed in and we want to seed the local cache.
  Future<List<ChatMessage>> fetchRemote({int limit = 100}) async {
    final client = ChatbotSupabaseService.instance.clientOrNull;
    final userId = ChatbotSupabaseService.instance.currentUserId;
    if (client == null || userId == null) return const [];
    try {
      final rows = await client
          .from('chat_history')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: true)
          .limit(limit);
      return (rows as List)
          .map((r) => ChatMessage.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
