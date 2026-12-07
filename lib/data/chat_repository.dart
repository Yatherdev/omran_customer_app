import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Amazon-style support chat (Stage 3).
/// - conversation tied to a request, summary header fetched separately
/// - topic quick-replies, receipts (sent/delivered/read), typing via presence
/// - image/file attachments in the chat-media bucket
/// - system messages render distinctly; internal notes never reach customer
/// - idempotent sends via client_msg_id
class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  String get _uid => _client.auth.currentUser!.id;

  // -- reads -----------------------------------------------------------------

  Future<List<Conversation>> fetchConversations() async {
    final convs = await _client
        .from('conversations')
        .select('id, type, request_id, status, topic, rating, closed_at, created_at')
        .eq('customer_id', _uid)
        .order('created_at', ascending: false);

    final result = <Conversation>[];
    for (final c in convs) {
      final last = await _client
          .from('messages')
          .select('body, kind, created_at')
          .eq('conversation_id', c['id'] as String)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      result.add(Conversation(
        id: c['id'] as String,
        type: c['type'] as String? ?? 'request',
        requestId: c['request_id'] as String?,
        status: c['status'] as String? ?? 'open',
        topic: c['topic'] as String?,
        rating: (c['rating'] as num?)?.toInt(),
        lastMessage: last?['body'] as String?,
        lastMessageAt: last?['created_at'] as String?,
        closedAt: c['closed_at'] as String?,
      ));
    }
    return result;
  }

  Future<Conversation?> fetchConversation(String id) async {
    final c = await _client
        .from('conversations')
        .select('id, type, request_id, status, topic, rating, closed_at, created_at')
        .eq('id', id)
        .maybeSingle();
    if (c == null) return null;
    return Conversation(
      id: c['id'] as String,
      type: c['type'] as String? ?? 'request',
      requestId: c['request_id'] as String?,
      status: c['status'] as String? ?? 'open',
      topic: c['topic'] as String?,
      rating: (c['rating'] as num?)?.toInt(),
      closedAt: c['closed_at'] as String?,
    );
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final rows = await _client
        .from('messages')
        .select('id, conversation_id, sender_id, kind, body, media_path, '
            'internal, created_at, delivered_at, read_at')
        .eq('conversation_id', conversationId)
        .order('created_at');
    return [
      for (final r in rows)
        ChatMessage(
          id: r['id'] as String,
          conversationId: r['conversation_id'] as String,
          senderId: r['sender_id'] as String,
          kind: r['kind'] as String? ?? 'text',
          body: r['body'] as String?,
          mediaPath: r['media_path'] as String?,
          internal: r['internal'] as bool? ?? false,
          createdAt: r['created_at'] as String,
          deliveredAt: r['delivered_at'] as String?,
          readAt: r['read_at'] as String?,
          mine: r['sender_id'] == _uid,
        ),
    ];
  }

  /// Signed URL for an attachment (chat-media bucket).
  Future<String> attachmentUrl(String path) =>
      _client.storage.from('chat-media').createSignedUrl(path, 3600);

  // -- writes ----------------------------------------------------------------

  /// Send text. [clientMsgId] must be generated once per composed message and
  /// reused on retry so a double tap never creates a duplicate.
  Future<String> sendMessage(String conversationId, String body,
      {String? topic, String? clientMsgId}) async {
    if (topic != null) {
      await setTopic(conversationId, topic);
    }
    final res = await _client.rpc<String>('send_chat_message', params: {
      'p_conversation_id': conversationId,
      'p_body': body,
      'p_kind': 'text',
      'p_client_msg_id': clientMsgId ?? _uuid.v4(),
    });
    return res;
  }

  /// Upload + send an image or file attachment.
  Future<String> sendAttachment(
    String conversationId,
    File file, {
    required String kind, // 'image' | 'file'
    String? caption,
    String? clientMsgId,
  }) async {
    final ext = file.path.split('.').last;
    final path = '$conversationId/${_uuid.v4()}.$ext';
    await _client.storage
        .from('chat-media')
        .upload(path, file, fileOptions: const FileOptions(upsert: false));
    final res = await _client.rpc<String>('send_chat_message', params: {
      'p_conversation_id': conversationId,
      'p_body': caption,
      'p_kind': kind,
      'p_media_path': path,
      'p_client_msg_id': clientMsgId ?? _uuid.v4(),
    });
    return res;
  }

  Future<void> setTopic(String conversationId, String topic) =>
      _client.rpc<void>('set_conversation_topic', params: {
        'p_conversation_id': conversationId,
        'p_topic': topic,
      });

  /// Called when the chat screen opens: incoming messages -> delivered.
  Future<void> markDelivered(String conversationId) => _client
      .rpc<void>('mark_conversation_delivered',
          params: {'p_conversation_id': conversationId});

  /// Called when the customer actually views the messages -> read.
  Future<void> markRead(String conversationId) => _client.rpc<void>(
      'mark_conversation_read',
      params: {'p_conversation_id': conversationId});

  Future<void> rateConversation(String conversationId, int rating) =>
      _client.rpc<void>('rate_conversation', params: {
        'p_conversation_id': conversationId,
        'p_rating': rating,
      });

  /// Open (or create) the request conversation for C10.
  Future<String> openRequestChat(String requestId) async {
    final res = await _client.rpc<String>(
      'ensure_request_conversation',
      params: {'p_request_id': requestId},
    );
    return res;
  }

  // -- realtime ---------------------------------------------------------------

  /// Live message inserts for one conversation.
  RealtimeChannel messagesChannel(String conversationId) => _client
      .channel('chat-$conversationId')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: conversationId,
        ),
        callback: (_) {},
      );

  /// Typing indicator via presence (no table). Customer broadcasts
  /// {typing: true/false}; staff app reads the same channel.
  RealtimeChannel typingChannel(String conversationId) =>
      _client.channel('typing-$conversationId');
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(supabaseClientProvider)),
);
