/// طلبات التعديل على العرض أو الطلب.
library;

import '../../core/json_num.dart';

class ChangeRequest {
  const ChangeRequest({
    required this.id,
    required this.description,
    this.priceImpact,
    this.durationDays,
    required this.status,
    this.staffNote,
    required this.createdAt,
  });

  final String id;
  final String description;
  final double? priceImpact;
  final int? durationDays;
  final String status;
  final String? staffNote;
  final String createdAt;

  factory ChangeRequest.fromJson(Map<String, dynamic> j) => ChangeRequest(
        id: j['id'] as String,
        description: j['description'] as String? ?? '',
        priceImpact: asDoubleOrNull(j['price_impact']),
        durationDays: asIntOrNull(j['duration_days']),
        status: j['status'] as String? ?? 'pending_quote',
        staffNote: j['staff_note'] as String?,
        createdAt: j['created_at'] as String? ?? '',
      );
}
