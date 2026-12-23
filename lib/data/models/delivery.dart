/// التسليم والضمان بعده.
library;

import '../../core/json_num.dart';

class Delivery {
  const Delivery({
    required this.id,
    required this.deliveredAt,
    this.rating,
    this.review,
    this.warrantyMonths,
    this.warrantyStart,
    this.warrantyEnd,
  });

  final String id;
  final String deliveredAt;
  final int? rating;
  final String? review;
  final int? warrantyMonths;
  final String? warrantyStart;
  final String? warrantyEnd;

  factory Delivery.fromJson(Map<String, dynamic> j) => Delivery(
        id: j['id'] as String,
        deliveredAt: j['delivered_at'] as String? ?? '',
        rating: asIntOrNull(j['rating']),
        review: j['review'] as String?,
        warrantyMonths: asIntOrNull(j['warranty_months']),
        warrantyStart: j['warranty_start'] as String?,
        warrantyEnd: j['warranty_end'] as String?,
      );
}
