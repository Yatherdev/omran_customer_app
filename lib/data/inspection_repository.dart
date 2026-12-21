import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';

class InspectionRepository {
  InspectionRepository(this._client);

  final SupabaseClient _client;

  Future<Map<String, dynamic>?> latest(String requestId) async {
    final row = await _client
        .from('bookings')
        .select('id, status, scheduled_date, scheduled_time, address_ar, '
            'note, staff_note, requested_by, outcome_note, completed_at')
        .eq('request_id', requestId)
        .eq('kind', 'inspection')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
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
    ref.watch(realtimeDbTickProvider);
    return ref.watch(inspectionRepositoryProvider).latest(requestId);
  },
);
