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
    this.hintAr,
    required this.isRequired,
    required this.maxPhotos,
    required this.sort,
  });

  final String id;
  final String key;
  final String labelAr;
  final String? hintAr;
  final bool isRequired;
  final int maxPhotos;
  final int sort;
}

class Manufacturer {
  const Manufacturer({
    required this.id,
    required this.name,
    required this.kind,
    required this.priceTier,
    this.logoPath,
    this.catalogYear,
  });

  final String id;
  final String name;
  final String kind; // countertop | mdf | veneer | acrylic | other
  final int priceTier;
  final String? logoPath;
  final int? catalogYear;
}

class CatalogColor {
  const CatalogColor({
    required this.id,
    required this.manufacturerId,
    required this.code,
    required this.nameAr,
    this.swatchPath,
    this.hex,
    this.thicknessMm,
    this.sheetSize,
    this.finish,
    this.texture,
  });

  final String id;
  final String manufacturerId;
  final String code;
  final String nameAr;
  final String? swatchPath;
  final String? hex;
  final double? thicknessMm;
  final String? sheetSize;
  final String? finish;
  final String? texture;

  factory CatalogColor.fromJson(Map<String, dynamic> j) => CatalogColor(
    id: j['id'] as String,
    manufacturerId: j['manufacturer_id'] as String,
    code: j['code'] as String,
    nameAr: j['name_ar'] as String,
    swatchPath: j['swatch_image_path'] as String?,
    hex: j['hex'] as String?,
    thicknessMm: (j['thickness_mm'] as num?)?.toDouble(),
    sheetSize: j['sheet_size'] as String?,
    finish: j['finish'] as String?,
    texture: j['texture'] as String?,
  );
}

class MaterialChoice {
  const MaterialChoice({
    required this.id,
    required this.requestId,
    this.requestPhotoId,
    required this.manufacturerId,
    required this.colorId,
    this.note,
    this.sampleRequested = false,
  });

  final String id;
  final String requestId;
  final String? requestPhotoId;
  final String manufacturerId;
  final String colorId;
  final String? note;
  final bool sampleRequested;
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

// ---- quotes (C7/C8), contracts (C12), chat (C10), expert notes (C18) ----

class QuoteItem {
  const QuoteItem({
    required this.id,
    required this.kind,
    required this.title,
    this.spec = const {},
    this.qty = 1,
    this.unit,
    this.unitPrice = 0,
    this.lineTotal = 0,
    this.availabilityStatus,
    this.feasibilityStatus,
    this.availabilityReason,
    this.feasibilityReason,
    this.sort = 0,
  });

  final String id;
  final String kind;
  final String title;
  final Map<String, dynamic> spec;
  final double qty;
  final String? unit;
  final double unitPrice;
  final double lineTotal;
  final String? availabilityStatus;
  final String? feasibilityStatus;
  final String? availabilityReason;
  final String? feasibilityReason;
  final int sort;
}

class QuoteVersion {
  const QuoteVersion({
    required this.id,
    required this.versionNo,
    required this.status,
    this.validUntil,
    this.paymentTerms,
    this.warrantyTerms,
    this.subtotal = 0,
    this.transport = 0,
    this.installation = 0,
    this.total = 0,
    this.customerResponse,
    this.items = const [],
  });

  final String id;
  final int versionNo;
  final String status;
  final String? validUntil;
  final String? paymentTerms;
  final String? warrantyTerms;
  final double subtotal;
  final double transport;
  final double installation;
  final double total;
  final String? customerResponse;
  final List<QuoteItem> items;
}

class Contract {
  const Contract({
    required this.id,
    required this.quoteVersionId,
    required this.status,
    this.approvalMethod,
    this.approvedAt,
    this.frozen = false,
  });

  final String id;
  final String quoteVersionId;
  final String status;
  final String? approvalMethod;
  final String? approvedAt;
  final bool frozen;
}

class Conversation {
  const Conversation({
    required this.id,
    required this.type,
    this.requestId,
    required this.status,
    this.lastMessage,
    this.lastMessageAt,
  });

  final String id;
  final String type;
  final String? requestId;
  final String status;
  final String? lastMessage;
  final String? lastMessageAt;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.kind,
    this.body,
    this.mediaPath,
    this.internal = false,
    required this.createdAt,
    this.mine = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String kind;
  final String? body;
  final String? mediaPath;
  final bool internal;
  final String createdAt;
  final bool mine;
}

class PhotoAnnotation {
  const PhotoAnnotation({
    required this.id,
    required this.x,
    required this.y,
    required this.text,
    this.reply,
    this.createdAt,
  });

  final String id;
  final double x;
  final double y;
  final String text;
  final String? reply;
  final String? createdAt;

  factory PhotoAnnotation.fromJson(Map<String, dynamic> j) => PhotoAnnotation(
        id: j['id'] as String? ?? '',
        x: (j['x'] as num?)?.toDouble() ?? 0,
        y: (j['y'] as num?)?.toDouble() ?? 0,
        text: j['text'] as String? ?? '',
        reply: j['reply'] as String?,
        createdAt: j['created_at'] as String?,
      );
}
