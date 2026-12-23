/// مراحل التصنيع وصورها.
library;

import '../../core/json_num.dart';

class ProductionStage {
  const ProductionStage({
    required this.id,
    required this.nameAr,
    required this.status,
    required this.sort,
    this.completedAt,
    this.eta,
    this.customerNote,
    this.delayReason,
  });

  final String id;
  final String nameAr;
  final String status; // pending | active | done | delayed
  final int sort;
  final String? completedAt;
  final String? eta;
  final String? customerNote;
  final String? delayReason;

  factory ProductionStage.fromJson(Map<String, dynamic> j) =>
      ProductionStage(
        id: j['id'] as String,
        nameAr: j['name_ar'] as String? ?? '',
        status: j['status'] as String? ?? 'pending',
        sort: asInt(j['sort'], 0),
        completedAt: j['completed_at'] as String?,
        eta: j['eta'] as String?,
        customerNote: j['customer_note'] as String?,
        delayReason: j['delay_reason'] as String?,
      );
}

class ProductionPhoto {
  const ProductionPhoto({
    required this.id,
    this.stageId,
    required this.storagePath,
    this.caption,
    required this.sort,
  });

  final String id;
  final String? stageId;
  final String storagePath;
  final String? caption;
  final int sort;

  factory ProductionPhoto.fromJson(Map<String, dynamic> j) =>
      ProductionPhoto(
        id: j['id'] as String,
        stageId: j['stage_id'] as String?,
        storagePath: j['storage_path'] as String,
        caption: j['caption'] as String?,
        sort: asInt(j['sort'], 0),
      );
}
