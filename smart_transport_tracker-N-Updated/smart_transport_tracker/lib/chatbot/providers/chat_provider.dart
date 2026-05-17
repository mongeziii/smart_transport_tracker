import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/chat_message.dart';
import '../models/transport_context.dart';
import '../repositories/chat_repository.dart';
import '../services/ai_engine_service.dart';
import '../services/demo_data_service.dart';
import '../services/supabase_service.dart';

/// Immutable UI state held by the chat notifier.
class ChatState extends Equatable {
  const ChatState({
    this.messages = const [],
    this.suggestions = const [
      'Nearest taxi',
      'Route delays',
      'Cheapest route',
      'Weather today',
    ],
    this.isTyping = false,
    this.isLoading = true,
    this.context,
  });

  final List<ChatMessage> messages;
  final List<String> suggestions;
  final bool isTyping;
  final bool isLoading;
  final TransportContext? context;

  ChatState copyWith({
    List<ChatMessage>? messages,
    List<String>? suggestions,
    bool? isTyping,
    bool? isLoading,
    TransportContext? context,
  }) =>
      ChatState(
        messages: messages ?? this.messages,
        suggestions: suggestions ?? this.suggestions,
        isTyping: isTyping ?? this.isTyping,
        isLoading: isLoading ?? this.isLoading,
        context: context ?? this.context,
      );

  @override
  List<Object?> get props =>
      [messages, suggestions, isTyping, isLoading, context];
}

/// Owns the chat conversation and orchestrates AI responses, caching,
/// and remote sync.
class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier({
    AIEngineService? engine,
    ChatRepository? repository,
    DemoTransportDataService? data,
  })  : _engine = engine ?? AIEngineService.instance,
        _repo = repository ?? ChatRepository.instance,
        _data = data ?? DemoTransportDataService.instance,
        super(const ChatState()) {
    _bootstrap();
  }

  final AIEngineService _engine;
  final ChatRepository _repo;
  final DemoTransportDataService _data;
  final _uuid = const Uuid();

  Future<void> _bootstrap() async {
    final ctx = _data.currentContext();
    // Try remote first, fall back to local cache.
    var cached = await _repo.fetchRemote();
    if (cached.isEmpty) {
      cached = await _repo.loadCachedMessages();
    }
    if (cached.isEmpty) {
      final greeting = _engine.greet(userName: ctx.userName);
      final intro = ChatMessage(
        id: _uuid.v4(),
        text: greeting,
        sender: SenderType.assistant,
        createdAt: DateTime.now(),
        confidence: 1.0,
        intent: 'greeting',
      );
      cached = [intro];
      await _repo.saveMessage(intro);
    }
    state = state.copyWith(
      messages: cached,
      context: ctx,
      isLoading: false,
    );
  }

  /// Sends a user message and triggers an AI response.
  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isTyping) return;

    final userMessage = ChatMessage(
      id: _uuid.v4(),
      text: trimmed,
      sender: SenderType.user,
      createdAt: DateTime.now(),
      userId: ChatbotSupabaseService.instance.currentUserId,
    );
    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isTyping: true,
    );
    await _repo.saveMessage(userMessage);

    // Simulate AI "thinking" — keeps the typing animation visible.
    await Future.delayed(const Duration(milliseconds: 700));

    final ctx = state.context ?? _data.currentContext();
    final reply = _engine.generate(trimmed, ctx);
    final aiMessage = ChatMessage(
      id: _uuid.v4(),
      text: reply.text,
      sender: SenderType.assistant,
      createdAt: DateTime.now(),
      confidence: reply.confidence,
      intent: reply.intent.name,
    );

    state = state.copyWith(
      messages: [...state.messages, aiMessage],
      isTyping: false,
      suggestions:
          reply.suggestions.isEmpty ? state.suggestions : reply.suggestions,
    );
    await _repo.saveMessage(aiMessage);
  }

  /// Wipes both local and remote conversation, then re-bootstraps.
  Future<void> clearChat() async {
    await _repo.clearLocal();
    await _repo.clearRemote();
    state = const ChatState(isLoading: true);
    await _bootstrap();
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>(
  (ref) => ChatNotifier(),
);
