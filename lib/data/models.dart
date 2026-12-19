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

/// One measurement field defined per section (category_field_defs).
class FieldDef {
  const FieldDef({
    required this.id,
    required this.categoryId,
    required this.fieldKey,
    required this.labelAr,
    this.hintAr,
    required this.required,
    required this.sort,
  });

  final String id;
  final String categoryId;
  final String fieldKey;
  final String labelAr;
  final String? hintAr;
  final bool required;
  final int sort;

  factory FieldDef.fromJson(Map<String, dynamic> j) => FieldDef(
        id: j['id'] as String,
        categoryId: j['category_id'] as String,
        fieldKey: j['field_key'] as String,
        labelAr: j['label_ar'] as String,
        hintAr: j['hint_ar'] as String?,
        required: j['required'] as bool? ?? false,
        sort: j['sort'] as int? ?? 0,
      );
}

/// One answered field value (request_field_values).
/// valueCm is null when the source is «unknown» / «not measured».
class FieldValue {
  const FieldValue({
    required this.fieldKey,
    required this.labelAr,
    this.valueCm,
    required this.source,
    this.sort = 0,
  });

  final String fieldKey;
  final String labelAr;
  final double? valueCm;
  final String source; // measured | estimated | unknown
  final int sort;

  factory FieldValue.fromJson(Map<String, dynamic> j) => FieldValue(
        fieldKey: j['field_key'] as String,
        labelAr: j['label_ar'] as String,
        valueCm: (j['value_cm'] as num?)?.toDouble(),
        source: j['source'] as String? ?? 'unknown',
        sort: j['sort'] as int? ?? 0,
      );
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
    this.boardPrice,
    this.priceUnit,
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

  /// Public selling price shown as a from-price in the catalog.
  final double? boardPrice;
  final String? priceUnit; // sheet | m2 | piece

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
    boardPrice: (j['board_price'] as num?)?.toDouble(),
    priceUnit: j['price_unit'] as String?,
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
    sort: j['sort'] as int? ?? 0,
    roomIndex: (j['room_index'] as int?) ?? 0,
  );
}

// quotes, contracts, chat, expert notes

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


class Conversation {
  const Conversation({
    required this.id,
    required this.type,
    this.requestId,
    required this.status,
    this.topic,
    this.rating,
    this.lastMessage,
    this.lastMessageAt,
    this.closedAt,
  });

  final String id;
  final String type;
  final String? requestId;
  final String status;
  final String? topic;
  final int? rating;
  final String? lastMessage;
  final String? lastMessageAt;
  final String? closedAt;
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
    this.deliveredAt,
    this.readAt,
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
  final String? deliveredAt;
  final String? readAt;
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

// execution phase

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
        sort: j['sort'] as int? ?? 0,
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
        sort: j['sort'] as int? ?? 0,
      );
}

class Payment {
  const Payment({
    required this.id,
    required this.label,
    required this.amount,
    this.dueDate,
    required this.status,
    this.paidAt,
    this.receiptPath,
    required this.sort,
  });

  final String id;
  final String label;
  final double amount;
  final String? dueDate;
  final String status; // paid | due | upcoming | overdue
  final String? paidAt;
  final String? receiptPath;
  final int sort;

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'] as String,
        label: j['label'] as String? ?? '',
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        dueDate: j['due_date'] as String?,
        status: j['status'] as String? ?? 'upcoming',
        paidAt: j['paid_at'] as String?,
        receiptPath: j['receipt_path'] as String?,
        sort: j['sort'] as int? ?? 0,
      );
}

class Booking {
  const Booking({
    required this.id,
    required this.kind,
    required this.scheduledAt,
    required this.status,
    this.note,
  });

  final String id;
  final String kind; // visit | measurement | delivery | installation
  final String scheduledAt;
  final String status; // requested | confirmed | done | cancelled
  final String? note;

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: j['id'] as String,
        kind: j['kind'] as String? ?? 'visit',
        scheduledAt: j['scheduled_at'] as String? ?? '',
        status: j['status'] as String? ?? 'requested',
        note: j['note'] as String?,
      );
}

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
        priceImpact: (j['price_impact'] as num?)?.toDouble(),
        durationDays: j['duration_days'] as int?,
        status: j['status'] as String? ?? 'pending_quote',
        staffNote: j['staff_note'] as String?,
        createdAt: j['created_at'] as String? ?? '',
      );
}

/// One color of a manufacturer's catalog (material_colors).
/// The sheet price is not read: showing it to the customer is an open
/// decision, so no screen has it.
class MaterialColorOption {
  const MaterialColorOption({
    required this.id,
    required this.manufacturerId,
    required this.code,
    required this.nameAr,
    this.hex,
    this.swatchPath,
    this.finish,
    this.thicknessMm,
  });

  final String id;
  final String manufacturerId;
  final String code;
  final String nameAr;

  /// «#RRGGBB» أو null لو اللون مالوش قيمة معرّفة.
  final String? hex;
  final String? swatchPath;
  final String? finish;
  final double? thicknessMm;

  factory MaterialColorOption.fromJson(Map<String, dynamic> j) =>
      MaterialColorOption(
        id: j['id'] as String,
        manufacturerId: j['manufacturer_id'] as String,
        code: j['code'] as String? ?? '',
        nameAr: j['name_ar'] as String? ?? '',
        hex: j['hex'] as String?,
        swatchPath: j['swatch_image_path'] as String?,
        finish: j['finish'] as String?,
        thicknessMm: (j['thickness_mm'] as num?)?.toDouble(),
      );
}

/// مصنع ألواح ومقاساته اللي العميل بيختار منها.
class MaterialManufacturer {
  const MaterialManufacturer({
    required this.id,
    required this.name,
    required this.kind,
    required this.colors,
  });

  final String id;
  final String name;
  final String kind;
  final List<MaterialColorOption> colors;
}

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
        rating: j['rating'] as int?,
        review: j['review'] as String?,
        warrantyMonths: j['warranty_months'] as int?,
        warrantyStart: j['warranty_start'] as String?,
        warrantyEnd: j['warranty_end'] as String?,
      );
}
