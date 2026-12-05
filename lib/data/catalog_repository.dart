import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Read-only access to the catalog tables (categories, photo slots,
/// manufacturers, material colors). Writes happen through staff tools.
class CatalogRepository {
  CatalogRepository(this._client);

  final SupabaseClient _client;

  Future<List<Category>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select('id, name_ar, image_path, sort')
        .eq('active', true)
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

  Future<List<PhotoSlotDef>> fetchPhotoSlots(String categoryId) async {
    final rows = await _client
        .from('category_photo_slots')
        .select('id, key, label_ar, required, max_photos, sort')
        .eq('category_id', categoryId)
        .order('sort');
    return [
      for (final r in rows)
        PhotoSlotDef(
          id: r['id'] as String,
          key: r['key'] as String,
          labelAr: r['label_ar'] as String,
          isRequired: r['required'] as bool? ?? false,
          maxPhotos: r['max_photos'] as int? ?? 5,
          sort: r['sort'] as int? ?? 0,
        ),
    ];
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
