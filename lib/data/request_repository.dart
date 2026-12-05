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
  Future<String> addPhoto({
    required String requestId,
    required String slotKey,
    required List<int> bytes,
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
          'kind': 'reference',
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

  Future<void> updatePhotoNote(String photoId, String? note) async {
    await _client
        .from('request_photos')
        .update({'note': note})
        .eq('id', photoId);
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
