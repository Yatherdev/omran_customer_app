import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';
import '../core/workshop_info.dart';

/// RPC access for the order journey screens (spec omran-order-journey).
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

  Future<Map<String, dynamic>> receipt(String requestId) =>
      _call('get_order_receipt', requestId);
  // get_order_review_v2: نفس شكل get_order_review بالظبط، بس
  // annotations على الصور فيها الدبابيس المُرسلة للعميل بس.
  Future<Map<String, dynamic>> review(String requestId) =>
      _call('get_order_review_v2', requestId);
  Future<Map<String, dynamic>> contract(String requestId) =>
      _call('get_order_contract', requestId);
  Future<Map<String, dynamic>> stages(String requestId) =>
      _call('get_order_stages', requestId);
  Future<Map<String, dynamic>> journey(String requestId) =>
      _call('get_order_journey', requestId);

  /// طلب تحقق نهائي على عرض سعر مُرسل. العميل بس اللي يقدر يناديها:
  /// الخادم بيرفض أي حد تاني بـ not_request_owner.
  Future<String> requestVerification(String versionId) async {
    final res = await _client.rpc<dynamic>('request_verification', params: {
      'p_version_id': versionId,
    });
    return res as String;
  }

  Future<void> saveNoteReply(String noteId, String body) =>
      _client.rpc<dynamic>('save_review_note_reply',
          params: {'p_note_id': noteId, 'p_body': body});

  Future<int> sendReplies(String requestId) async {
    final res = await _client.rpc<dynamic>('send_review_replies',
        params: {'p_request_id': requestId});
    return (Map<String, dynamic>.from(res as Map)['sent'] as num?)
            ?.toInt() ??
        0;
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

  Future<void> signContract(String requestId, String name, String device) =>
      _client.rpc<dynamic>('sign_contract', params: {
        'p_request_id': requestId,
        'p_name_ar': name,
        'p_device': device,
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
final orderReviewProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, requestId) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(journeyRepositoryProvider).review(requestId);
});

/// رحلة الطلب: المراحل، التكلفة، وهل فيه عرض ولا لسه (`has_quote`).
/// زرار «عرض السعر» بيقفل من هنا، مش من صف الطلب.
final orderJourneyProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, requestId) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(journeyRepositoryProvider).journey(requestId);
});

final workshopNameProvider = FutureProvider<String>((ref) async {
  final v =
      await ref.watch(journeyRepositoryProvider).configValue('workshop_name_ar');
  return v.trim().isEmpty ? WorkshopInfo.name : v;
});
