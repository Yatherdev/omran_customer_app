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

  /// Creates the delivery record (staff marks delivered; customer confirms
  /// receipt + rates). Upserts on request_id.
  Future<void> submitDelivery({
    required String requestId,
    int? rating,
    String? review,
    String? signaturePath,
  }) async {
    final existing = await fetchDelivery(requestId);
    final row = {
      'customer_id': _uid,
      'request_id': requestId,
      'signature_path': signaturePath,
      'rating': rating,
      'review': review,
    };
    if (existing == null) {
      await _client.from('deliveries').insert(row);
    } else {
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
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => DeliveryRepository(ref.watch(supabaseClientProvider)),
);
