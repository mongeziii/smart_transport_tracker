import 'package:equatable/equatable.dart';

/// Who sent a chat message.
enum SenderType { user, assistant, system }

extension SenderTypeX on SenderType {
  static SenderType fromString(String value) =>
      SenderType.values.firstWhere(
        (s) => s.name == value,
        orElse: () => SenderType.user,
      );
}

/// A single chat message, persisted locally (Hive) and remotely (Supabase).
class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.createdAt,
    this.userId,
    this.confidence,
    this.intent,
  });

  final String id;
  final String text;
  final SenderType sender;
  final DateTime createdAt;
  final String? userId;
  final double? confidence; // 0..1, only for assistant messages
  final String? intent;     // detected intent, only for assistant messages

  bool get isUser => sender == SenderType.user;
  bool get isAssistant => sender == SenderType.assistant;
  bool get isSystem => sender == SenderType.system;

  ChatMessage copyWith({
    String? id,
    String? text,
    SenderType? sender,
    DateTime? createdAt,
    String? userId,
    double? confidence,
    String? intent,
  }) =>
      ChatMessage(
        id: id ?? this.id,
        text: text ?? this.text,
        sender: sender ?? this.sender,
        createdAt: createdAt ?? this.createdAt,
        userId: userId ?? this.userId,
        confidence: confidence ?? this.confidence,
        intent: intent ?? this.intent,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'message': text,
        'sender_type': sender.name,
        'confidence': confidence,
        'intent': intent,
        'created_at': createdAt.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        userId: json['user_id'] as String?,
        text: json['message'] as String,
        sender: SenderTypeX.fromString(json['sender_type'] as String),
        confidence: (json['confidence'] as num?)?.toDouble(),
        intent: json['intent'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  @override
  List<Object?> get props =>
      [id, text, sender, createdAt, userId, confidence, intent];
}
