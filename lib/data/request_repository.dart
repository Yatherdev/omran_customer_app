import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Customer request drafts and their photos. Status changes go through
/// submit_request() only - direct status writes are blocked by RLS.
class RequestRepository {
  RequestRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  /// Escape hatch for one-off reads (e.g. expert profile name).
  SupabaseClient get client => _client;

  Future<String> createDraft({required String categoryId}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('not signed in');
    final row = await _client
        .from('requests')
        .insert({
          'customer_id': userId,
          'category_id': categoryId,
          'draft': true,
          'status': 'draft',
          'created_by': userId,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<Map<String, dynamic>?> fetchRequest(String id) async {
    return _client
        .from('requests')
        .select('*, categories(name_ar)')
        .eq('id', id)
        .maybeSingle();
  }

  /// Generic draft-field update for screens that save several columns at once.
  Future<void> updateFields(String requestId, Map<String, dynamic> fields) async {
    await _client.from('requests').update(fields).eq('id', requestId);
  }

  /// Light details step (C5): size mode + optional measurements/notes.
  Future<void> saveDetails(
    String requestId, {
    String? sizeMode,
    double? widthCm,
    double? depthCm,
    double? heightCm,
    double? budgetMin,
    double? budgetMax,
    String? notes,
  }) async {
    await _client
        .from('requests')
        .update({
          'size_mode': sizeMode,
          'width_cm': widthCm,
          'depth_cm': depthCm,
          'height_cm': heightCm,
          'budget_min': budgetMin,
          'budget_max': budgetMax,
          'notes': notes,
        })
        .eq('id', requestId);
  }

  /// All requests of the signed-in customer, newest first (C19).
  Future<List<Map<String, dynamic>>> fetchMyRequests() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    return _client
        .from('requests')
        .select('id, status, draft, category_id, work_type, work_subtype, '
            'rejection_reason, created_at, categories(name_ar)')
        .eq('customer_id', userId)
        .order('created_at', ascending: false);
  }

  /// Work type chosen on C24: counter | upholstery | painting.
  /// [subtype] is free text, used for the paint category.
  Future<void> saveWorkType(
    String requestId, {
    required String workType,
    String? subtype,
  }) async {
    await _client.from('requests').update({
      'work_type': workType,
      'work_subtype': subtype,
    }).eq('id', requestId);
  }

  Future<List<RequestPhoto>> fetchPhotos(String requestId) async {
    final rows = await _client
        .from('request_photos')
        .select()
        .eq('request_id', requestId)
        .order('sort')
        .order('created_at');
    return [for (final r in rows) RequestPhoto.fromJson(r)];
  }

  /// Uploads bytes to request-media and records the row. Returns the new id.
  /// [kind]: reference | place | expert_request. [slotKey]: category slot key
  /// or place-shot key (wall/corner/tape) for kind=place.
  Future<String> addPhoto({
    required String requestId,
    required String slotKey,
    required List<int> bytes,
    String kind = 'reference',
    String contentType = 'image/jpeg',
    String? note,
  }) async {
    final userId = _client.auth.currentUser?.id;
    final photoId = _uuid.v4();
    final path = '$requestId/$photoId.jpg';
    await _client.storage.from('request-media').uploadBinary(
      path,
      Uint8List.fromList(bytes),
      fileOptions: FileOptions(contentType: contentType),
    );
    final row = await _client
        .from('request_photos')
        .insert({
          'request_id': requestId,
          'slot_key': slotKey,
          'kind': kind,
          'storage_path': path,
          'note': note,
          'sort': 0,
          'uploaded_by': userId,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> deletePhoto(RequestPhoto photo) async {
    await _client.storage.from('request-media').remove([photo.storagePath]);
    await _client.from('request_photos').delete().eq('id', photo.id);
  }

  /// Customer cancels a pre-contract request via the cancel_request RPC.
  Future<void> cancelRequest(String requestId) async {
    await _client.rpc<void>(
      'cancel_request',
      params: {'p_request_id': requestId},
    );
  }

  Future<void> updatePhotoNote(String photoId, String? note) async {
    await _client
        .from('request_photos')
        .update({'note': note})
        .eq('id', photoId);
  }

  // ---- material choices (C25-C27) -------------------------------------

  Future<void> addMaterialChoice({
    required String requestId,
    String? requestPhotoId,
    required String manufacturerId,
    required String colorId,
    String? note,
    bool sampleRequested = false,
  }) async {
    await _client.from('request_material_choices').insert({
      'request_id': requestId,
      'request_photo_id': requestPhotoId,
      'manufacturer_id': manufacturerId,
      'color_id': colorId,
      'note': note,
      'sample_requested': sampleRequested,
    });
  }

  /// Place photos (kind=place) for C17 review.
  Future<List<RequestPhoto>> fetchPlacePhotos(String requestId) async {
    final rows = await _client
        .from('request_photos')
        .select()
        .eq('request_id', requestId)
        .eq('kind', 'place')
        .order('created_at');
    return [for (final r in rows) RequestPhoto.fromJson(r)];
  }

  Future<List<MaterialChoice>> fetchMaterialChoices(String requestId) async {
    final rows = await _client
        .from('request_material_choices')
        .select('id, request_id, request_photo_id, manufacturer_id, color_id, note, sample_requested')
        .eq('request_id', requestId);
    return [
      for (final r in rows)
        MaterialChoice(
          id: r['id'] as String,
          requestId: r['request_id'] as String,
          requestPhotoId: r['request_photo_id'] as String?,
          manufacturerId: r['manufacturer_id'] as String,
          colorId: r['color_id'] as String,
          note: r['note'] as String?,
          sampleRequested: r['sample_requested'] as bool? ?? false,
        ),
    ];
  }

  Future<void> deleteMaterialChoice(String id) async {
    await _client.from('request_material_choices').delete().eq('id', id);
  }

  /// draft -> submitted via the RPC (validates required slots, assigns expert).
  Future<Map<String, dynamic>> submit(String requestId) async {
    final res = await _client.rpc<Map<String, dynamic>>(
      'submit_request',
      params: {'p_request_id': requestId},
    );
    return res;
  }
}

final requestRepositoryProvider = Provider<RequestRepository>(
  (ref) => RequestRepository(ref.watch(supabaseClientProvider)),
);
