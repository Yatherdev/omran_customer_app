/// Plain data models for the customer entry flow.
/// Server is the source of truth; these mirror table rows.
library;

class Category {
  const Category({
    required this.id,
    required this.nameAr,
    this.imagePath,
  });

  final String id;
  final String nameAr;
  final String? imagePath;
}

class PhotoSlotDef {
  const PhotoSlotDef({
    required this.id,
    required this.key,
    required this.labelAr,
    required this.isRequired,
    required this.maxPhotos,
    required this.sort,
  });

  final String id;
  final String key;
  final String labelAr;
  final bool isRequired;
  final int maxPhotos;
  final int sort;
}

class RequestPhoto {
  const RequestPhoto({
    required this.id,
    required this.requestId,
    required this.slotKey,
    required this.kind,
    required this.storagePath,
    this.thumbPath,
    this.note,
    this.sort = 0,
  });

  final String id;
  final String requestId;
  final String? slotKey;
  final String kind; // reference | place | expert_request
  final String storagePath;
  final String? thumbPath;
  final String? note;
  final int sort;

  factory RequestPhoto.fromJson(Map<String, dynamic> j) => RequestPhoto(
    id: j['id'] as String,
    requestId: j['request_id'] as String,
    slotKey: j['slot_key'] as String?,
    kind: j['kind'] as String? ?? 'reference',
    storagePath: j['storage_path'] as String,
    thumbPath: j['thumb_path'] as String?,
    note: j['note'] as String?,
    sort: j['sort'] as int? ?? 0,
  );
}
