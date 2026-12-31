import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'models.dart';
import '../core/json_num.dart';

/// محادثة واحدة لكل طلب.
///
/// صفوف `request_expert_names` → خريطة requestId → اسم الخبير.
/// الدالة بترجّع مفتاح `request_id` (مش `assigned_expert_id`).
Map<String, String> expertNamesFromRows(List<dynamic> rows) {
  final out = <String, String>{};
  for (final r in rows) {
    final row = r as Map;
    final name = (row['expert_name'] as String?)?.trim() ?? '';
    final id = row['request_id'] as String?;
    if (id != null && name.isNotEmpty) out[id] = name;
  }
  return out;
}

/// الشات مش قايمة أشخاص: العميل بيفتح محادثة الطلب نفسه، والخبير المسؤول عن
/// الطلب هو اللي بيرد جواها. الصف ده بيجمع اللي شاشة المحادثات بتحتاجه في
/// قراءتين بس (طلبات + محادثات)، عشان الصفحة ما تعملش رحلة لكل صف لوحده.
class OrderThread {
  const OrderThread({
    required this.requestId,
    required this.orderNumber,
    required this.title,
    required this.requestStatus,
    this.conversationId,
    this.conversationStatus,
    this.expertName,
  });

  final String requestId;
  final String orderNumber;
  final String title;

  /// حالة الطلب نفسه (requests.status) — بتظهر في سطر الطلب.
  final String requestStatus;

  final String? conversationId;
  final String? conversationStatus;
  final String? expertName;

  bool get hasConversation => conversationId != null;

  /// المحادثة مستنية رد العميل.
  bool get waitingCustomer => conversationStatus == 'waiting_customer';

  bool get closed => conversationStatus == 'closed';
}

/// محادثة دعم مربوطة بالطلب:
/// - الملخص بيتقرا لوحده
/// - إيصالات (sent/delivered/read)، ومؤشر كتابة عبر presence
/// - نص بس: مفيش إرسال صور ولا ملفات (قرار أحمد)، والمرفقات القديمة
///   مابتعرضش
/// - الرسايل النظامية بتتعرض لوحدها؛ الملاحظات الداخلية مبتوصلش للعميل
/// - إرسال idempotent عبر client_msg_id
/// مفتاح الرسالة الواحدة.
///
/// بيتولد مرة واحدة، وبيتعاد استخدامه لو الإرسال فشل، وبيتصفّر بعد النجاح —
/// فالضغط مرتين أو إعادة المحاولة ما بيعملوش رسالتين.
class PendingSendKey {
  PendingSendKey(this._newId);

  final String Function() _newId;
  String? _current;

  String get value => _current ??= _newId();

  void clear() => _current = null;
}

/// عقد الشات اللي الشاشات بتتعامل معاه.
///
/// الهدف: الشاشة تقدر تتجرّب بـfake من غير Supabase حقيقي، والكود
/// الإنتاجي يفضل زي ما هو — نفس النداءات ونفس الترتيب.
abstract interface class ChatApi {
  Future<List<OrderThread>> fetchOrderThreads();
  Future<String?> fetchExpertName(String requestId);
  Future<Conversation?> fetchConversation(String id);
  Future<List<ChatMessage>> fetchMessages(String conversationId,
      {int limit, String? before});
  Future<bool> hasOlderMessages(String conversationId, String createdAt);
  Future<String> attachmentUrl(String path);
  Future<String> sendMessage(String conversationId, String body,
      {String? clientMsgId});
  Future<void> markDelivered(String conversationId);
  Future<void> markRead(String conversationId);
  Future<void> rateConversation(String conversationId, int rating);
  Future<String> openRequestChat(String requestId);

  /// Open (or create) the customer's general conversation: no request behind it.
  Future<String> openGeneralChat();

  /// قناة أحداث المحادثة: إدراج رسايل + تحديث صف المحادثة.
  /// بيرجّع القناة بعد الاشتراك — الشاشات تلغيها في dispose.
  RealtimeChannel conversationEventsChannel(
    String conversationId, {
    required void Function() onMessagesChanged,
    required void Function() onConversationChanged,
  });

  /// قناة «يكتب الآن» عبر presence — نفس اسم قناة تطبيق الموظفين.
  RealtimeChannel typingChannel(String conversationId);
}

class ChatRepository implements ChatApi {
  ChatRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  /// الجلسة ممكن تنتهي في نص الاستخدام — بنرجع فاضي بدل ما الكود يقع.
  String get _uid => _client.auth.currentUser?.id ?? '';

  // -- reads -----------------------------------------------------------------

  /// كل طلبات العميل مع محادثتها (لو موجودة) واسم الخبير المسؤول.
  @override
  Future<List<OrderThread>> fetchOrderThreads() async {
    final uid = customerId;
    final requests = await readOrderRequests(uid);
    if (requests.isEmpty) return const [];

    final ids = [for (final r in requests) r['id'] as String];
    final conversations = await readRequestConversations(uid, ids);
    final convByRequest = <String, Map<String, dynamic>>{};
    for (final row in conversations) {
      final requestId = row['request_id'] as String?;
      if (requestId != null) convByRequest[requestId] = row;
    }

    final hasExpert = requests.any((r) => r['assigned_expert_id'] != null);
    // اسم الخبير مش من profiles مباشرة: RLS بتسمح للعميل يقرا بروفايله هو بس.
    // الدالة بترجّع الاسم لصاحب الطلب (أو الستاف) بعد ما تتحقق من الطلب.
    final expertNames = <String, String>{};
    if (hasExpert) {
      expertNames.addAll(expertNamesFromRows(await readExpertNames(ids)));
    }

    return [
      for (final r in requests)
        OrderThread(
          requestId: r['id'] as String,
          orderNumber: (r['order_number'] as String?)?.trim() ?? '',
          title: (r['categories'] as Map?)?['name_ar'] as String? ?? 'طلب',
          requestStatus: r['status'] as String? ?? '',
          conversationId: convByRequest[r['id']]?['id'] as String?,
          conversationStatus: convByRequest[r['id']]?['status'] as String?,
          expertName: expertNames[r['id']],
        ),
    ];
  }

  /// اسم الخبير المسؤول عن الطلب، أو null لو لسه محدش اتعيّن.
  @override
  Future<String?> fetchExpertName(String requestId) async {
    final rows = await readExpertNames([requestId]);
    return expertNamesFromRows(rows).values.firstOrNull;
  }

  // -- قراءات شاشة المحادثات ------------------------------------------------
  // مفصولة عشان العقد نفسه يبقى مثبت: إيه اللي بيتبعت للدالة (معرّفات
  // طلبات) وإيه اللي بيرجع منها (اسم لكل `request_id`).

  /// صاحب الطلبات اللي بنقرا لها.
  @visibleForTesting
  String get customerId => _uid;

  @visibleForTesting
  Future<List<Map<String, dynamic>>> readOrderRequests(
    String customerId,
  ) async {
    final rows = await _client
        .from('requests')
        .select('id, order_number, status, assigned_expert_id, created_at, '
            'categories(name_ar)')
        .eq('customer_id', customerId)
        .eq('draft', false)
        .order('created_at', ascending: false);
    return [
      for (final r in rows as List) r as Map<String, dynamic>,
    ];
  }

  @visibleForTesting
  Future<List<Map<String, dynamic>>> readRequestConversations(
    String customerId,
    List<String> requestIds,
  ) async {
    final rows = await _client
        .from('conversations')
        .select('id, request_id, status')
        .eq('customer_id', customerId)
        .eq('type', 'request')
        .inFilter('request_id', requestIds);
    return [
      for (final c in rows as List) c as Map<String, dynamic>,
    ];
  }

  /// `request_expert_names` بتاخد معرّفات **طلبات**، مش معرّفات خبراء.
  @visibleForTesting
  Future<List<dynamic>> readExpertNames(List<String> requestIds) =>
      _client.rpc<List<dynamic>>(
        'request_expert_names',
        params: {'p_request_ids': requestIds},
      );

  @override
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
      rating: asIntOrNull(c['rating']),
      closedAt: c['closed_at'] as String?,
    );
  }

  /// آخر [limit] رسالة بس (الأحدث أول في القراءة، وبعدين بنقلبها)، عشان
  /// فتح محادثة قديمة ما ينزّلش التاريخ كله كل مرة.
  /// [before] بيكمّل الأقدم: بيرجّع اللي قبل التاريخ ده بس.
  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId,
      {int limit = 200, String? before}) async {
    var query = _client
        .from('messages')
        .select('id, conversation_id, sender_id, kind, body, media_path, '
            'internal, created_at, delivered_at, read_at')
        .eq('conversation_id', conversationId);
    if (before != null) query = query.lt('created_at', before);
    final rows =
        await query.order('created_at', ascending: false).limit(limit);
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
    ].reversed.toList();
  }

  /// فيه رسالة أقدم من [createdAt]؟ بيستخدمه الشات عشان يعرف يعرض
  /// «الرسائل الأقدم» ولا لأ — قراية صف واحد بس.
  @override
  Future<bool> hasOlderMessages(String conversationId, String createdAt) async {
    final rows = await _client
        .from('messages')
        .select('id')
        .eq('conversation_id', conversationId)
        .lt('created_at', createdAt)
        .limit(1);
    return rows.isNotEmpty;
  }

  /// Signed URL for an attachment (chat-media bucket).
  @override
  Future<String> attachmentUrl(String path) =>
      _client.storage.from('chat-media').createSignedUrl(path, 3600);

  // -- writes ----------------------------------------------------------------

  /// Send text. [clientMsgId] must be generated once per composed message and
  /// reused on retry so a double tap never creates a duplicate.
  @override
  Future<String> sendMessage(String conversationId, String body,
      {String? clientMsgId}) async {
    final res = await _client.rpc<String>('send_chat_message', params: {
      'p_conversation_id': conversationId,
      'p_body': body,
      'p_kind': 'text',
      'p_client_msg_id': clientMsgId ?? _uuid.v4(),
    });
    return res;
  }

  /// Called when the chat screen opens: incoming messages -> delivered.
  @override
  Future<void> markDelivered(String conversationId) => _client
      .rpc<void>('mark_conversation_delivered',
          params: {'p_conversation_id': conversationId});

  /// Called when the customer actually views the messages -> read.
  @override
  Future<void> markRead(String conversationId) => _client.rpc<void>(
      'mark_conversation_read',
      params: {'p_conversation_id': conversationId});

  @override
  Future<void> rateConversation(String conversationId, int rating) =>
      _client.rpc<void>('rate_conversation', params: {
        'p_conversation_id': conversationId,
        'p_rating': rating,
      });

  /// Open (or create) the request conversation.
  @override
  Future<String> openRequestChat(String requestId) async {
    final res = await _client.rpc<String>(
      'ensure_request_conversation',
      params: {'p_request_id': requestId},
    );
    return res;
  }

  /// محادثة من غير طلب: سؤال عن الأسعار أو الخامات قبل ما يبعت طلب.
  @override
  Future<String> openGeneralChat() async {
    final res = await _client.rpc<String>('ensure_general_conversation');
    return res;
  }

  // -- realtime ---------------------------------------------------------------

  /// Typing indicator via presence (no table). Customer broadcasts
  /// {typing: true/false}; staff app reads the same channel.
  @override
  RealtimeChannel typingChannel(String conversationId) =>
      _client.channel('typing-$conversationId');

  @override
  RealtimeChannel conversationEventsChannel(
    String conversationId, {
    required void Function() onMessagesChanged,
    required void Function() onConversationChanged,
  }) {
    final channel = _client
        .channel('chat-msgs-$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (_) => onMessagesChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'conversations',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: conversationId,
          ),
          callback: (_) => onConversationChanged(),
        );
    channel.subscribe();
    return channel;
  }
}

/// الشاشات بتقرا النوع المجرّد، فتقدر تستبدله بـfake في الاختبار.
final chatRepositoryProvider = Provider<ChatApi>(
  (ref) => ChatRepository(ref.watch(supabaseClientProvider)),
);

/// رابط الملف الموقّع: بيتقرا مرة لكل مسار ويفضل ثابت، عشان الفقاعة
/// ما ترجعش سبينر مع كل تحديث للشاشة.
final chatAttachmentUrlProvider =
    FutureProvider.autoDispose.family<String, String>((ref, path) {
  return ref.watch(chatRepositoryProvider).attachmentUrl(path);
});

/// محادثة الطلب نفسه — نفس اللي تفاصيل الطلب بتفتحها
/// (ensure_request_conversation)، مش قايمة المحادثات.
final requestConversationProvider = FutureProvider.autoDispose
    .family<String, String>(
      (ref, requestId) =>
          ref.watch(chatRepositoryProvider).openRequestChat(requestId),
    );
