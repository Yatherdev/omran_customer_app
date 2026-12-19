// عقد شاشة المحادثات عند نقطة الاستخدام نفسها: إيه اللي بيتبعت لـ
// `request_expert_names` (معرّفات طلبات، مش معرّفات خبراء)، وإزاي الاسم
// بيرجع ويتحط على الطلب (المفتاح `request_id`).
//
// التستات دي بتمسك `fetchOrderThreads` مش الـhelper، لأن الغلطتين اللي
// اتصححوا كانوا في الاستدعاء نفسه ومحدش كان بيحرسهم.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// عميل مش بيتلمس: كل قراءة في [_RecordingChat] متجاوزة.
class _NoClient implements SupabaseClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingChat extends ChatRepository {
  _RecordingChat({
    required this.requests,
    this.conversations = const <Map<String, dynamic>>[],
    this.expertRows = const <dynamic>[],
  }) : super(_NoClient());

  final List<Map<String, dynamic>> requests;
  final List<Map<String, dynamic>> conversations;
  final List<dynamic> expertRows;

  /// آخر معرّفات اتبعتت للدالة، أو null لو ما اتناداتش خالص.
  List<String>? sentRequestIds;
  int expertCalls = 0;

  @override
  String get customerId => 'customer-1';

  @override
  Future<List<Map<String, dynamic>>> readOrderRequests(String customerId) async =>
      requests;

  @override
  Future<List<Map<String, dynamic>>> readRequestConversations(
    String customerId,
    List<String> requestIds,
  ) async => conversations;

  @override
  Future<List<dynamic>> readExpertNames(List<String> requestIds) async {
    expertCalls++;
    sentRequestIds = requestIds;
    return expertRows;
  }
}

Map<String, dynamic> _request(String id, {String? expertId}) => <String, dynamic>{
  'id': id,
  'order_number': 'OM-000${id.substring(1)}',
  'status': 'in_production',
  'assigned_expert_id': expertId,
  'created_at': '2026-12-01T10:00:00Z',
  'categories': <String, dynamic>{'name_ar': 'مطبخ'},
};

void main() {
  group('fetchOrderThreads', () {
    test('بيتبعت للدالة معرّفات الطلبات مش معرّفات الخبراء', () async {
      final repo = _RecordingChat(
        requests: [
          _request('r1', expertId: 'expert-a'),
          _request('r2', expertId: 'expert-b'),
        ],
      );

      await repo.fetchOrderThreads();

      expect(repo.sentRequestIds, <String>['r1', 'r2']);
      expect(repo.sentRequestIds, isNot(contains('expert-a')));
    });

    test('اسم الخبير بيرجع لكل طلب بمفتاح request_id', () async {
      final repo = _RecordingChat(
        requests: [
          _request('r1', expertId: 'expert-a'),
          _request('r2', expertId: 'expert-b'),
        ],
        expertRows: <dynamic>[
          <String, dynamic>{'request_id': 'r1', 'expert_name': 'م. كريم'},
        ],
      );

      final threads = await repo.fetchOrderThreads();

      expect(threads[0].expertName, 'م. كريم');
      // الطلب التاني مالوش اسم في الرد: null، مش اسم الطلب الأول.
      expect(threads[1].expertName, isNull);
    });

    test('مفيش خبير متعيّن: الدالة مش بتتنادى أصلاً', () async {
      final repo = _RecordingChat(requests: [_request('r1')]);

      final threads = await repo.fetchOrderThreads();

      expect(repo.expertCalls, 0);
      expect(threads.single.expertName, isNull);
    });

    test('المحادثة بتتربط بالطلب من request_id', () async {
      final repo = _RecordingChat(
        requests: [_request('r1', expertId: 'expert-a')],
        conversations: <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'c1',
            'request_id': 'r1',
            'status': 'waiting_customer',
          },
        ],
      );

      final thread = (await repo.fetchOrderThreads()).single;

      expect(thread.conversationId, 'c1');
      expect(thread.waitingCustomer, isTrue);
    });
  });
}
