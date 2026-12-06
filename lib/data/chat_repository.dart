import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Conversations and messages (C10). Internal staff notes are filtered
/// by RLS - the customer never receives them.
class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  /// My conversations, newest activity first, with a last-message preview.
  Future<List<Conversation>> fetchConversations() async {
    final convs = await _client
        .from('conversations')
        .select('id, type, request_id, status, created_at')
        .eq('customer_id', _client.auth.currentUser!.id)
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
        lastMessage: last?['body'] as String?,
        lastMessageAt: last?['created_at'] as String?,
      ));
    }
    return result;
  }

  /// Messages of one conversation (RLS hides internal ones).
  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final myId = _client.auth.currentUser?.id;
    final rows = await _client
        .from('messages')
        .select('id, conversation_id, sender_id, kind, body, media_path, internal, created_at')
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
          mine: r['sender_id'] == myId,
        ),
    ];
  }

  /// Send a text message. Returns the inserted row id.
  Future<String> sendMessage(String conversationId, String body) async {
    final row = await _client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': _client.auth.currentUser!.id,
          'kind': 'text',
          'body': body,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// Open (or create) the request conversation for C10.
  Future<String> openRequestChat(String requestId) async {
    final res = await _client.rpc<String>(
      'ensure_request_conversation',
      params: {'p_request_id': requestId},
    );
    return res;
  }
}

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(supabaseClientProvider)),
);
