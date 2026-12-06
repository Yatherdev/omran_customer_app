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
