/// صور الطلب: صور المرجع والمكان والملاحظات.
library;

import '../../core/json_num.dart';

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
    this.roomIndex = 0,
  });

  final String id;
  final String requestId;
  final String? slotKey;
  final String kind; // reference | place | expert_request
  final String storagePath;
  final String? thumbPath;
  final String? note;
  final int sort;

  /// 0-based room this photo belongs to inside a full-furnishing order.
  final int roomIndex;

  factory RequestPhoto.fromJson(Map<String, dynamic> j) => RequestPhoto(
    id: j['id'] as String,
    requestId: j['request_id'] as String,
    slotKey: j['slot_key'] as String?,
    kind: j['kind'] as String? ?? 'reference',
    storagePath: j['storage_path'] as String,
    thumbPath: j['thumb_path'] as String?,
    note: j['note'] as String?,
    sort: asInt(j['sort'], 0),
    roomIndex: asInt(j['room_index'], 0),
  );
}
