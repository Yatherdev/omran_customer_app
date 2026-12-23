/// المحادثات والرسائل وتعليقات الصور.
library;

import '../../core/json_num.dart';

class Conversation {
  const Conversation({
    required this.id,
    required this.type,
    this.requestId,
    required this.status,
    this.topic,
    this.rating,
    this.lastMessage,
    this.lastMessageAt,
    this.closedAt,
  });

  final String id;
  final String type;
  final String? requestId;
  final String status;
  final String? topic;
  final int? rating;
  final String? lastMessage;
  final String? lastMessageAt;
  final String? closedAt;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.kind,
    this.body,
    this.mediaPath,
    this.internal = false,
    required this.createdAt,
    this.deliveredAt,
    this.readAt,
    this.mine = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String kind;
  final String? body;
  final String? mediaPath;
  final bool internal;
  final String createdAt;
  final String? deliveredAt;
  final String? readAt;
  final bool mine;
}

class PhotoAnnotation {
  const PhotoAnnotation({
    required this.id,
    required this.x,
    required this.y,
    required this.text,
    this.reply,
    this.createdAt,
  });

  final String id;
  final double x;
  final double y;
  final String text;
  final String? reply;
  final String? createdAt;

  factory PhotoAnnotation.fromJson(Map<String, dynamic> j) => PhotoAnnotation(
        id: j['id'] as String? ?? '',
        x: asDouble(j['x'], 0),
        y: asDouble(j['y'], 0),
        text: j['text'] as String? ?? '',
        reply: j['reply'] as String?,
        createdAt: j['created_at'] as String?,
      );
}
