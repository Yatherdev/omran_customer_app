import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Deliveries: customer confirms receipt, rates, and signs.
class DeliveryRepository {
  DeliveryRepository(this._client);

  final SupabaseClient _client;

  String get _uid =>
      _client.auth.currentUser?.id ??
      (throw StateError('not signed in'));

  Future<Delivery?> fetchDelivery(String requestId) async {
    final row = await _client
        .from('deliveries')
        .select()
        .eq('request_id', requestId)
        .maybeSingle();
    return row == null ? null : Delivery.fromJson(row);
  }

  /// Staff records the delivery; the customer only rates/reviews/signs on
  /// the existing row. Throws when staff has not recorded it yet.
  Future<void> submitDelivery({
    required String requestId,
    int? rating,
    String? review,
    String? signaturePath,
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
          'signature_path': signaturePath ?? existing.signaturePath,
        })
        .eq('id', existing.id);
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => DeliveryRepository(ref.watch(supabaseClientProvider)),
);
