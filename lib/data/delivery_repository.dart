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

/// تسليم مستني تقييم: العميل لسه ما قيّمش، والدايلوج لسه ماوصلش حده.
/// بيرجّع أحدث واحد بس — الدايلوج بيظهر لتسليم واحد في المرة.
class PendingDeliveryRating {
  const PendingDeliveryRating({
    required this.deliveryId,
    required this.requestId,
    required this.orderNumber,
    required this.deliveredAtIso,
  });

  final String deliveryId;
  final String requestId;
  final String orderNumber;
  final String deliveredAtIso;
}

extension DeliveryRatingPrompt on DeliveryRepository {
  /// التسليم اللي يستاهل دايلوج دلوقتي: حالته مسلَّم في الطلب، ومفيش تقييم،
  /// وعرضناه عليه أقل من مرتين.
  Future<PendingDeliveryRating?> pendingRatingPrompt() async {
    final rows = await _client
        .from('deliveries')
        .select('id, request_id, delivered_at, requests(order_number, status)')
        .eq('customer_id', _client.auth.currentUser?.id ?? '')
        .filter('rating', 'is', null)
        // الدايلوج بيظهر مرتين بالكتير: أول فتح، ومرة تانية لو ضغط «بعدين».
        .lt('rating_prompt_seen_count', 2)
        // آخر أسبوع بس: تسليم قديم خلص حكايته، ومش محتاجين نطارد بيه العميل.
        .gte('delivered_at',
            DateTime.now().subtract(const Duration(days: 7)).toIso8601String())
        .order('delivered_at', ascending: false)
        .limit(5);
    for (final row in (rows as List)) {
      final map = row as Map<String, dynamic>;
      final req = map['requests'];
      final status = req is Map ? '${req['status'] ?? ''}' : '';
      if (status != 'delivered') continue;
      return PendingDeliveryRating(
        deliveryId: '${map['id']}',
        requestId: '${map['request_id']}',
        orderNumber: req is Map ? '${req['order_number'] ?? ''}' : '',
        deliveredAtIso: '${map['delivered_at'] ?? ''}',
      );
    }
    return null;
  }

  /// تعليم الدايلوج إنه اتشاف — عدّاد على مستوى الحساب مش الجهاز، وبيه
  /// يظهر مرة تانية بس.
  Future<void> markRatingPrompted(String deliveryId) async {
    await _client.rpc<dynamic>(
      'customer_mark_delivery_rating_prompted',
      params: {'p_delivery_id': deliveryId},
    );
  }
}

/// التسليم المستني تقييم، بيتقرا مرة مع فتح التطبيق.
final pendingDeliveryRatingProvider =
    FutureProvider.autoDispose<PendingDeliveryRating?>((ref) async {
  final repo = ref.watch(deliveryRepositoryProvider);
  try {
    return await repo.pendingRatingPrompt();
  } catch (_) {
    return null;
  }
});

final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => DeliveryRepository(ref.watch(supabaseClientProvider)),
);

/// تسليم الطلب — تاريخ التسليم للعداد على صفحة الإنتاج.
final requestDeliveryProvider = FutureProvider.autoDispose
    .family<Delivery?, String>(
  (ref, id) => ref.watch(deliveryRepositoryProvider).fetchDelivery(id),
);
