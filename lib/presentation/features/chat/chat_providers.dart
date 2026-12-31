part of 'chat_screen.dart';

final messagesProvider = FutureProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, conversationId) {
            ref.watch(realtimeTickProvider(DbTickKind.chat));
      return ref.watch(chatRepositoryProvider).fetchMessages(conversationId);
    });

final conversationProvider = FutureProvider.autoDispose
    .family<Conversation?, String>((ref, conversationId) {
            ref.watch(realtimeTickProvider(DbTickKind.chat));
      return ref
          .watch(chatRepositoryProvider)
          .fetchConversation(conversationId);
    });

/// ملخص الطلب اللي المحادثة بتاعته: الاسم، الرقم، الحالة.
final _orderSummaryProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, String?>(
      (ref, requestId) => requestId == null
          ? Future.value()
          : ref.watch(requestRepositoryProvider).fetchRequest(requestId),
    );

/// الخبير المسؤول عن الطلب (اسمه في هيدر المحادثة).
final _expertProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, requestId) =>
      ref.watch(chatRepositoryProvider).fetchExpertName(requestId),
);
