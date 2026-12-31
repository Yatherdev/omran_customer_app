import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'realtime_db_tick.dart';
import '../core/json_num.dart';

/// ضمانات العميل: صف لكل قسم بعداد أيام جاي من السيرفر.
class WarrantyRepository {
  WarrantyRepository(this._client);
  final SupabaseClient _client;

  Future<List<SectionWarranty>> fetchMine() async {
    final res = await _client.rpc<dynamic>('get_my_warranties');
    return [
      for (final row in (res as List? ?? const []))
        SectionWarranty.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }
}

final warrantyRepositoryProvider = Provider<WarrantyRepository>(
  (ref) => WarrantyRepository(ref.watch(supabaseClientProvider)),
);

final myWarrantiesProvider = FutureProvider.autoDispose<List<SectionWarranty>>((ref) {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  return ref.watch(warrantyRepositoryProvider).fetchMine();
});

enum WarrantyState { active, expired, pending }

class SectionWarranty {
  const SectionWarranty({
    required this.id,
    required this.requestId,
    required this.orderNumber,
    required this.titleAr,
    required this.months,
    required this.startsOn,
    required this.endsOn,
    required this.daysLeft,
    required this.state,
    this.noteAr,
  });

  final String id;
  final String requestId;
  final String orderNumber;
  final String titleAr;
  final int months;
  final String startsOn;
  final String endsOn;
  final int daysLeft;
  final WarrantyState state;
  final String? noteAr;

  bool get isActive => state == WarrantyState.active;

  factory SectionWarranty.fromJson(Map<String, dynamic> j) => SectionWarranty(
        id: j['id'] as String? ?? '',
        requestId: j['request_id'] as String? ?? '',
        orderNumber: j['order_number'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? 'قسم',
        months: asInt(j['months'], 0),
        startsOn: j['starts_on'] as String? ?? '',
        endsOn: j['ends_on'] as String? ?? '',
        daysLeft: asInt(j['days_left'], 0),
        state: switch (j['state']) {
          'expired' => WarrantyState.expired,
          'pending' => WarrantyState.pending,
          _ => WarrantyState.active,
        },
        noteAr: j['note_ar'] as String?,
      );
}
