import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/error_log.dart';
import 'auth_repository.dart';
import 'models.dart';

/// Read-only access to the catalog tables (categories and photo slots).
/// Writes happen through staff tools.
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

  /// نفس [signedUrl] لمجموعة مسارات مرة واحدة: النداءات بتمشي مع بعض
  /// (Future.wait) مش واحد ورا التاني، فشاشة فيها ٨ صور مابتدفعش ٨ رحلات
  /// شبكة متسلسلة قبل ما ترسم. الصورة اللي تفشل بتاخد '' زي الأول.
  Future<Map<String, String>> signedUrls(
    String bucket,
    Iterable<String> paths,
  ) async {
    final wanted = <String>[
      for (final p in paths)
        if (p.isNotEmpty) p,
    ];
    final out = <String, String>{};
    await Future.wait(<Future<void>>[
      for (final path in wanted)
        () async {
          try {
            out[path] = await signedUrl(bucket, path);
          } catch (e) {
            logError('catalog_repository.signedUrls', e);
            out[path] = '';
          }
        }(),
    ]);
    return out;
  }
}

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(supabaseClientProvider)),
);

/// Signed URLs for request-media paths. المفتاح = المسارات متجمعة بـ\n
/// (مفتاح ثابت للـprovider). المسارات الفاضية والفاشلة مش بترجع.
final requestMediaUrlsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>((ref, key) async {
  final urls = await ref
      .watch(catalogRepositoryProvider)
      .signedUrls('request-media', key.split('\n'));
  return {
    for (final e in urls.entries)
      if (e.value.isNotEmpty) e.key: e.value,
  };
});

/// كتالوج الأقسام: بيتقرا مرة واحدة ويفضل في الذاكرة طول الجلسة.
///
/// نفس الأقسام بتتطلب من اختيار الأوضة، ومن بداية الطلب، ومن المراجعة —
/// قراءة واحدة بتكفي التلاتة بدل تلات رحلات شبكة.
final categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);
