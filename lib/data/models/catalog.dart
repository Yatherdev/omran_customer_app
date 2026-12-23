/// كتالوج الخامات والأقسام: الفئات، الخامات، الألوان، وحقول المقاسات.
library;

import '../../core/json_num.dart';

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
        sort: asInt(j['sort'], 0),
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
        valueCm: asDoubleOrNull(j['value_cm']),
        source: j['source'] as String? ?? 'unknown',
        sort: asInt(j['sort'], 0),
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
    thicknessMm: asDoubleOrNull(j['thickness_mm']),
    sheetSize: j['sheet_size'] as String?,
    finish: j['finish'] as String?,
    texture: j['texture'] as String?,
    boardPrice: asDoubleOrNull(j['board_price']),
    priceUnit: j['price_unit'] as String?,
  );
}
