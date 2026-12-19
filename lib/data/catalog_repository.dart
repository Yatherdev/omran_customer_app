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

  /// Only customer-visible sections reach the app.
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
