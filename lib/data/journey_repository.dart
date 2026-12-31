import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';
import '../core/workshop_info.dart';
import '../core/json_num.dart';

/// RPC access for the order journey screens.
/// Every screen makes exactly one call; the server composes the snapshot.
class JourneyRepository {
  JourneyRepository(this._client);
  final SupabaseClient _client;

  Future<Map<String, dynamic>> _call(String fn, String requestId,
      [Map<String, dynamic>? params]) async {
    final res = await _client.rpc<dynamic>(fn, params: {
      'p_request_id': requestId,
      ...?params,
    });
    return Map<String, dynamic>.from(res as Map);
  }

  // get_order_review_v2: نفس شكل get_order_review بالظبط، بس
  // annotations على الصور فيها الدبابيس المُرسلة للعميل بس.
  Future<Map<String, dynamic>> review(String requestId) =>
      _call('get_order_review_v2', requestId);
  /// عقد الطلب. الطلب اللي فيه أكتر من عقد لازم يحدد `contractId`،
  /// وإلا السيرفر بيرجّع القايمة (`contracts`) والعميل يختار.
  Future<Map<String, dynamic>> contract(String requestId, {String? contractId}) =>
      _call(
        'get_order_contract',
        requestId,
        contractId == null ? null : {'p_contract_id': contractId},
      );
  Future<Map<String, dynamic>> stages(String requestId) =>
      _call('get_order_stages', requestId);
  Future<Map<String, dynamic>> journey(String requestId) =>
      _call('get_order_journey', requestId);

  Future<void> saveNoteReply(String noteId, String body) =>
      _client.rpc<dynamic>('save_review_note_reply',
          params: {'p_note_id': noteId, 'p_body': body});

  Future<int> sendReplies(String requestId) async {
    final res = await _client.rpc<dynamic>('send_review_replies',
        params: {'p_request_id': requestId});
    return asInt(Map<String, dynamic>.from(res as Map)['sent']);
  }

  /// العميل بيقفل مرحلة المراجعة لما تكون ملاحظات من غير طلب تعديل.
  /// الخادم بيرفض لو فيه تعديل معلّق (change_pending) أو الحالة غلط.
  Future<void> approveReview(String requestId) async {
    await _client.rpc<dynamic>('customer_approve_review', params: {
      'p_request_id': requestId,
    });
  }

  /// قرار العميل على طلب التعديل. الرفض بياخد ملاحظة مكتوبة بتوصل للموظفين.
  Future<String> respondToChange(
    String changeId,
    bool accept, {
    String? note,
  }) async {
    final res = await _client.rpc<dynamic>('respond_to_change', params: {
      'p_change_id': changeId,
      'p_accept': accept,
      'p_note': note,
    });
    return (res as Map)['state'] as String? ?? '';
  }

  /// توقيع العقد. `contractId` إلزامي عمليًا لما الطلب فيه أكتر من عقد:
  /// من غيره السيرفر بيرفض بـ`multiple_contracts`.
  Future<void> signContract(
    String requestId,
    String name,
    String device, {
    String? contractId,
  }) =>
      _client.rpc<dynamic>('sign_contract', params: {
        'p_request_id': requestId,
        'p_name_ar': name,
        'p_device': device,
        if (contractId != null) 'p_contract_id': contractId,
      });
  /// Owner-managed display strings (workshop name etc.).
  Future<String> configValue(String key) async {
    final row = await _client
        .from('app_config')
        .select('value')
        .eq('key', key)
        .maybeSingle();
    final v = row?['value'];
    return v is String ? v : '';
  }
}

final journeyRepositoryProvider = Provider<JourneyRepository>(
  (ref) => JourneyRepository(ref.watch(supabaseClientProvider)),
);

/// مراجعة الفريق لطلب: الملاحظات وطلب التعديل الحالي.
final orderReviewProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, requestId) {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  return ref.watch(journeyRepositoryProvider).review(requestId);
});

/// عقد الطلب: البنود والدفعات والتوقيع.
final orderContractProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, requestId) {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  ref.watch(realtimeTickProvider(DbTickKind.money));
  return ref.watch(journeyRepositoryProvider).contract(requestId);
});

/// نفس العقد، بس لوحدة محددة. المفتاح (الطلب، العقد): الطلب اللي فيه عقد
/// واحد بيتقرا بالطلب، واللي فيه أكتر من عقد بيتقرا عقد عقد.
final orderContractDocProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, (String, String?)>((ref, key) {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  ref.watch(realtimeTickProvider(DbTickKind.money));
  return ref
      .watch(journeyRepositoryProvider)
      .contract(key.$1, contractId: key.$2);
});

/// رحلة الطلب: المراحل، التكلفة، وهل فيه عرض ولا لسه (`has_quote`).
/// زرار «عرض السعر» بيقفل من هنا، مش من صف الطلب.
final orderJourneyProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, requestId) {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  ref.watch(realtimeTickProvider(DbTickKind.money));
  return ref.watch(journeyRepositoryProvider).journey(requestId);
});

final workshopNameProvider = FutureProvider<String>((ref) async {
  final v =
      await ref.watch(journeyRepositoryProvider).configValue('workshop_name_ar');
  return v.trim().isEmpty ? WorkshopInfo.name : v;
});
