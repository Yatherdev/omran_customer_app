import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'models.dart';
import 'models/full_furnishing.dart';
import 'section_questions.dart';
import '../presentation/features/request/full_furnishing_journey.dart';

/// Customer request drafts and their photos. Status changes go through
/// submit_request() only - direct status writes are blocked by RLS.
class RequestRepository {
  RequestRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  /// Escape hatch for one-off reads (e.g. expert profile name).
  SupabaseClient get client => _client;

  /// Journey v2: the draft is created on the first photo upload, before any
  /// section is picked — category_id stays null until the section screen.
  Future<String> createDraft({
    String? categoryId,
    OrderJourneyMode mode = OrderJourneyMode.full,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('not signed in');
    final row = await _client
        .from('requests')
        .insert({
          'customer_id': userId,
          if (categoryId != null) 'category_id': categoryId,
          'draft': true,
          'status': 'draft',
          'created_by': userId,
          'journey_mode': mode.name,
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
        // select صريح: عمود annotations مبقاش متاح للقراءة بعد
        // ميجريشن إخفاء الدبابيس — وselect(*) كان بيكسر كل الشاشات.
        // room_index لازم يكون موجود: ربط الصور بالأوض بيعتمد عليه.
        .select('id, request_id, slot_key, kind, storage_path, thumb_path, note, sort, created_at, room_index, room_id')
        .eq('request_id', requestId)
        .order('sort')
        .order('created_at');
    return [for (final r in rows) RequestPhoto.fromJson(r)];
  }

  /// Uploads bytes to request-media and records the row. Returns the new id.
  /// [kind]: reference | place | expert_request. [slotKey]: category slot key
  /// for the legacy slot flow, or null for free journey-v2 photos.
  Future<String> addPhoto({
    required String requestId,
    String? slotKey,
    required List<int> bytes,
    String kind = 'reference',
    String contentType = 'image/jpeg',
    String? note,
    int sort = 0,
    int roomIndex = 0,
    String ext = 'jpg',
  }) async {
    final userId = _client.auth.currentUser?.id;
    final photoId = _uuid.v4();
    final path = '$requestId/$photoId.$ext';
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
          'sort': sort,
          'room_index': roomIndex,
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
        .select('id, request_id, slot_key, kind, storage_path, thumb_path, note, sort, created_at, room_index, room_id')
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

  // ---- journey v2 (photos-first flow) -----------------------------------

  /// Section screen: pick the category for this draft.
  Future<void> saveSection(String requestId, String categoryId) =>
      _client
          .from('requests')
          .update({'category_id': categoryId})
          .eq('id', requestId);

  /// Place screen: readiness is required, photos optional.
  Future<void> savePlaceReady(String requestId, String ready) =>
      _client
          .from('requests')
          .update({'place_ready': ready})
          .eq('id', requestId);

  /// Level screen: economy | balanced | premium | recommend.
  Future<void> saveLevel(String requestId, String level) =>
      _client
          .from('requests')
          .update({'level': level})
          .eq('id', requestId);

  /// Needs screen: multi-select needs + priorities + budget band.
  Future<void> saveNeeds(
    String requestId, {
    List<String>? needs,
    List<String>? priorities,
    String? budgetBand,
  }) =>
      _client.from('requests').update({
        if (needs != null) 'needs': needs,
        if (priorities != null) 'priorities': priorities,
        if (budgetBand != null) 'budget_band': budgetBand,
      }).eq('id', requestId);

  /// Bundle sections: replace the room list for this request.
  Future<void> saveRooms(String requestId, List<String> categoryIds) async {
    await _client
        .from('request_rooms')
        .delete()
        .eq('request_id', requestId);
    if (categoryIds.isEmpty) return;
    await _client.from('request_rooms').insert([
      for (var i = 0; i < categoryIds.length; i++)
        {
          'request_id': requestId,
          'category_id': categoryIds[i],
          'sort': i,
        },
    ]);
  }

  Future<List<String>> fetchRoomIds(String requestId) async {
    final rows = await _client
        .from('request_rooms')
        .select('category_id')
        .eq('request_id', requestId)
        .order('sort');
    return [for (final r in rows) r['category_id'] as String];
  }

  /// Fields screen: upsert the answered field values for this request.
  Future<void> saveFieldValues(
    String requestId,
    List<FieldValue> values,
  ) async {
    for (final v in values) {
      await _client.from('request_field_values').upsert({
        'request_id': requestId,
        'field_key': v.fieldKey,
        'label_ar': v.labelAr,
        'value_cm': v.valueCm,
        'source': v.source,
        'sort': v.sort,
      }, onConflict: 'request_id,field_key');
    }
  }

  /// Full-furnishing submit: stores the whole per-room draft as one jsonb
  /// payload and mirrors one request_rooms row per room for staff filtering.
  Future<void> saveFullFurnishing(
    String requestId,
    FullFurnishingDraft draft,
  ) async {
    final cats = await _client.from('categories').select('id,name_ar');
    final nameToId = <String, String>{
      for (final c in cats) c['name_ar'] as String: c['id'] as String,
    };
    await _client.from('requests').update({
      'full_furnishing': draft.toRequestJson(),
    }).eq('id', requestId);
    await _client.from('request_rooms').delete().eq('request_id', requestId);
    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < draft.rooms.length; i++) {
      final cid = nameToId[sectionCategoryName[draft.rooms[i].sectionId]];
      if (cid != null) {
        rows.add({
          'request_id': requestId,
          'category_id': cid,
          'sort': i,
        });
      }
    }
    if (rows.isNotEmpty) {
      await _client.from('request_rooms').insert(rows);
    }
  }

  /// Display name of the expert assigned to this request, if any.
  Future<String?> fetchAssignedStaffName(String requestId) async {
    final row = await _client
        .from('requests')
        .select('assigned_expert_id')
        .eq('id', requestId)
        .maybeSingle();
    final id = row?['assigned_expert_id'] as String?;
    if (id == null) return null;
    final p = await _client
        .from('profiles')
        .select('full_name')
        .eq('id', id)
        .maybeSingle();
    return p?['full_name'] as String?;
  }

  Future<List<Map<String, dynamic>>> fetchFieldValues(String requestId) async {
    final rows = await _client
        .from('request_field_values')
        .select()
        .eq('request_id', requestId)
        .order('sort');
    return [for (final r in rows) Map<String, dynamic>.from(r)];
  }
}

/// خطأ إرسال الطلب مع سبب مفهوم للعميل.
///
/// الخادم بيرمي أكواد إنجليزي زي required_photos_missing، والعميل لازم
/// يشوف سبب يقدر يتصرف بناء عليه، مش «حصلت مشكلة».
class SubmitRequestException implements Exception {
  const SubmitRequestException(this.code, this.messageAr);

  /// الكود الخام من الخادم (فاضي لو الخطأ شبكة).
  final String code;

  /// الرسالة اللي بتتعرض للعميل.
  final String messageAr;

  /// الترجمة من كود الخادم لرسالة عربية. أي كود مش معروف بيرجع رسالة عامة.
  static SubmitRequestException from(Object error) {
    final text = error.toString();
    if (text.contains('request_already_submitted')) {
      return const SubmitRequestException(
        'request_already_submitted',
        'الطلب ده اتبعت خلاص.',
      );
    }
    if (text.contains('category_required')) {
      return const SubmitRequestException(
        'category_required',
        'اختار القسم الأول، وبعدها ابعت الطلب.',
      );
    }
    if (text.contains('required_photos_missing')) {
      return const SubmitRequestException(
        'required_photos_missing',
        'فيه صور مطلوبة ناقصة. ارجع للصور وكمّلها.',
      );
    }
    if (text.contains('not_request_owner') ||
        text.contains('request_not_found')) {
      return const SubmitRequestException(
        'not_owner',
        'الطلب ده مش موجود في حسابك. ارجع لطلباتي وحاول تاني.',
      );
    }
    return const SubmitRequestException(
      'unknown',
      'الإرسال مانفعش. اتأكد من النت وجرّب تاني.',
    );
  }

  /// true لما الطلب يكون اتبعت فعلاً (مش فشل حقيقي).
  bool get alreadySent => code == 'request_already_submitted';
}

final requestRepositoryProvider = Provider<RequestRepository>(
  (ref) => RequestRepository(ref.watch(supabaseClientProvider)),
);
