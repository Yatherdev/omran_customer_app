import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';

class InspectionRepository {
  InspectionRepository(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>?> latest(String requestId) async {
    // الحالة بتيجي محسوبة من الداتابيز: الميعاد اللي عدّى من غير تنفيذ
    // بيرجع 'missed'، ومعاه can_change/can_cancel لقفل الـ٢٤ ساعة.
    final rows = await _client.rpc<dynamic>(
      'customer_inspection_state_v2',
      params: {'p_request_id': requestId},
    );
    if (rows is! List || rows.isEmpty) return null;
    return Map<String, dynamic>.from(rows.first as Map);
  }

  Future<void> request(
    String requestId,
    DateTime date,
    String address,
    String? note, {
    TimeOfDay? time,
  }) {
    return _client.rpc<dynamic>('customer_request_inspection', params: {
      'p_request_id': requestId,
      'p_date': _day(date),
      'p_address': address,
      'p_note': note,
      'p_time': time == null ? null : _clock(time),
    });
  }

  /// تغيير ميعاد نفس الحجز — مش إلغاء وطلب جديد.
  Future<void> reschedule(
    String bookingId,
    DateTime date, {
    TimeOfDay? time,
  }) {
    return _client.rpc<dynamic>('customer_reschedule_inspection', params: {
      'p_booking_id': bookingId,
      'p_date': _day(date),
      'p_time': time == null ? null : _clock(time),
    });
  }

  /// قرار العميل على ميعاد اقترحته الشركة: موافقة أو رفض.
  Future<void> answerProposal(String bookingId, {required bool accept}) {
    return _client.rpc<dynamic>('customer_answer_inspection_proposal', params: {
      'p_booking_id': bookingId,
      'p_accept': accept,
    });
  }

  Future<void> cancel(String bookingId) {
    return _client.rpc<dynamic>('customer_cancel_inspection',
        params: {'p_booking_id': bookingId});
  }

  Future<void> saveMeasurements(
    String requestId,
    List<Map<String, dynamic>> values, {
    String? note,
  }) {
    return _client.rpc<dynamic>('customer_set_measurements', params: {
      'p_request_id': requestId,
      'p_values': values,
      'p_note': note,
    });
  }

  static String _clock(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:00';

  static String _day(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

final inspectionRepositoryProvider = Provider<InspectionRepository>(
  (ref) => InspectionRepository(ref.watch(supabaseClientProvider)),
);

final requestInspectionProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String>(
  (ref, requestId) {
        ref.watch(realtimeTickProvider(DbTickKind.orders));
    return ref.watch(inspectionRepositoryProvider).latest(requestId);
  },
);
