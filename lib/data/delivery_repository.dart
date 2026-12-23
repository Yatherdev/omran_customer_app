import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Deliveries: customer confirms receipt, rates, and signs.
class DeliveryRepository {
  DeliveryRepository(this._client);

  final SupabaseClient _client;

  Future<Delivery?> fetchDelivery(String requestId) async {
    final row = await _client
        .from('deliveries')
        .select()
        .eq('request_id', requestId)
        .maybeSingle();
    return row == null ? null : Delivery.fromJson(row);
  }

  /// Staff records the delivery; the customer only rates/reviews the
  /// existing row. Throws when staff has not recorded it yet.
  Future<void> submitDelivery({
    required String requestId,
    int? rating,
    String? review,
  }) async {
    final existing = await fetchDelivery(requestId);
    if (existing == null) {
      throw StateError('delivery_not_recorded');
    }
    await _client
        .from('deliveries')
        .update({
          'rating': rating,
          'review': review,
        })
        .eq('id', existing.id);
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => DeliveryRepository(ref.watch(supabaseClientProvider)),
);

/// تسليم الطلب — تاريخ التسليم للعداد على صفحة الإنتاج.
final requestDeliveryProvider = FutureProvider.autoDispose
    .family<Delivery?, String>(
  (ref, id) => ref.watch(deliveryRepositoryProvider).fetchDelivery(id),
);
