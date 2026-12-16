import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/error_log.dart';
import 'auth_repository.dart';
import 'models.dart';

/// Read-only access to the catalog tables (categories, photo slots,
/// manufacturers, material colors). Writes happen through staff tools.
class CatalogRepository {
  CatalogRepository(this._client);

  final SupabaseClient _client;

  /// Journey v2: only customer-visible sections reach the app.
  /// Legacy categories keep customer_visible = false (hidden, not deleted).
  Future<List<Category>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select('id, name_ar, image_path, sort')
        .eq('active', true)
        .eq('customer_visible', true)
        .order('sort');
    return [
      for (final r in rows)
        Category(
          id: r['id'] as String,
          nameAr: r['name_ar'] as String,
          imagePath: r['image_path'] as String?,
        ),
    ];
  }

  /// Journey v2: measurement field definitions for one section.
  Future<List<FieldDef>> fetchFieldDefs(String categoryId) async {
    final rows = await _client
        .from('category_field_defs')
        .select('id, category_id, field_key, label_ar, hint_ar, required, sort')
        .eq('category_id', categoryId)
        .order('sort');
    return [for (final r in rows) FieldDef.fromJson(r)];
  }

  Future<List<PhotoSlotDef>> fetchPhotoSlots(String categoryId) async {
    final rows = await _client
        .from('category_photo_slots')
        .select('id, key, label_ar, hint_ar, required, max_photos, sort')
        .eq('category_id', categoryId)
        .order('sort');
    return [
      for (final r in rows)
        PhotoSlotDef(
          id: r['id'] as String,
          key: r['key'] as String,
          labelAr: r['label_ar'] as String,
          hintAr: r['hint_ar'] as String?,
          isRequired: r['required'] as bool? ?? false,
          maxPhotos: r['max_photos'] as int? ?? 5,
          sort: r['sort'] as int? ?? 0,
        ),
    ];
  }

  /// Approved manufacturers, optionally filtered by kind.
  Future<List<Manufacturer>> fetchManufacturers({String? kind}) async {
    var query = _client
        .from('manufacturers')
        .select('id, name, kind, logo_path, price_tier, catalog_year');
    if (kind != null) query = query.eq('kind', kind);
    final rows = await query.order('name');
    return [
      for (final r in rows)
        Manufacturer(
          id: r['id'] as String,
          name: r['name'] as String,
          kind: r['kind'] as String,
          priceTier: r['price_tier'] as int? ?? 1,
          logoPath: r['logo_path'] as String?,
          catalogYear: r['catalog_year'] as int?,
        ),
    ];
  }

  /// All approved colors (for grouping/counts in C25 and the C26 grid).
  Future<List<CatalogColor>> fetchAllColors() async {
    final rows = await _client
        .from('material_colors')
        .select(
          'id, manufacturer_id, code, name_ar, swatch_image_path, hex, '
          'thickness_mm, sheet_size, finish, texture, board_price, price_unit',
        )
        .order('name_ar');
    return [for (final r in rows) CatalogColor.fromJson(r)];
  }

  /// Approved colors for one manufacturer.
  Future<List<CatalogColor>> fetchColors(String manufacturerId) async {
    final rows = await _client
        .from('material_colors')
        .select(
          'id, manufacturer_id, code, name_ar, swatch_image_path, hex, '
          'thickness_mm, sheet_size, finish, texture, board_price, price_unit',
        )
        .eq('manufacturer_id', manufacturerId)
        .order('name_ar');
    return [for (final r in rows) CatalogColor.fromJson(r)];
  }

  /// بايتات صورة من bucket خاص — ورقة «شارك طلبك» بتحط الصور جوه الـPDF،
  /// والـPDF بيتعمل على الجهاز فمحتاج البايتات مش لينك.
  /// بيرجع null لو التحميل فشل، عشان صورة واحدة ما توقفش الورقة.
  Future<Uint8List?> downloadBytes(String bucket, String path) async {
    try {
      return await _client.storage.from(bucket).download(path);
    } catch (e) {
      logError('catalog_repository.downloadBytes', e);
      return null;
    }
  }

  /// Signed URL (1h) for a private-bucket object. Public http(s) paths
  /// are returned as-is.
  Future<String> signedUrl(String bucket, String path) async {
    if (path.startsWith('http')) return path;
    final res = await _client.storage
        .from(bucket)
        .createSignedUrl(path, 3600);
    return res;
  }
}

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(supabaseClientProvider)),
);
