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

  /// The draft is created on the first photo upload, before any
  /// section is picked — category_id stays null until the section screen.
  Future<String> createDraft({String? categoryId}) async {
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

  /// Light details step: size mode + optional measurements/notes.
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

  /// All requests of the signed-in customer, newest first.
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

  /// Work type: counter | upholstery | painting.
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
  /// for the legacy slot flow, or null for free journey photos.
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
  ///
  /// [wasDraft]: الطلب مسودة، فبعد الإلغاء بيتشال من تاب «المسودات»
  /// (draft = false) ويفضل ظاهر في «المنتهية» بحالة «ملغي». الحالة نفسها
  /// بتتغير من الدالة بس — التحديث ده مش بيلمس status، فحارس الحالة ما بيشتغلش.
  Future<void> cancelRequest(String requestId, {bool wasDraft = false}) async {
    await _client.rpc<void>(
      'cancel_request',
      params: {'p_request_id': requestId},
    );
    if (wasDraft) {
      await _client
          .from('requests')
          .update({'draft': false})
          .eq('id', requestId);
    }
  }

  Future<void> updatePhotoNote(String photoId, String? note) async {
    await _client
        .from('request_photos')
        .update({'note': note})
        .eq('id', photoId);
  }

  // material choices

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

  /// Place photos (kind=place) for review.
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

  // journey (photos-first flow)

  /// Section screen: pick the category for this draft.
  Future<void> saveSection(String requestId, String categoryId) =>
      _client
          .from('requests')
          .update({'category_id': categoryId})
          .eq('id', requestId);

  /// Place screen: readiness is required, photos optional.
  ///
  /// ده مسار قديم بس: بيتكتب على الطلب كله، وبيستخدم في المسودة اللي لسه
  /// مالهاش أوضة (الطلب المفرد قبل اختيار الأوضة). أول ما يبقى فيه أوضة،
  /// القيمة بتتكتب على الأوضة نفسها — [saveRoomPlaceReady] أو مع
  /// [saveJourneyRooms].
  Future<void> savePlaceReady(String requestId, String ready) =>
      _client
          .from('requests')
          .update({'place_ready': ready})
          .eq('id', requestId);

  /// جاهزية مكان أوضة واحدة على صفها في `request_rooms` — الستاف بيقرا من
  /// هناك، والأوض التانية مابتتأثرش.
  Future<void> saveRoomPlaceReady(
    String requestId,
    int index,
    String ready,
  ) async {
    if (!placeReadyValues.contains(ready)) return;
    await _client
        .from('request_rooms')
        .update({'place_ready': ready})
        .eq('request_id', requestId)
        .eq('sort', index);
  }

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

  /// الرحلة: المكان الواحد اللي كل حاجة بتتكتب فيه
  ///
  /// الأوض بتتكتب في مكانين في نفس النداء: `requests.rooms` (الحمولة الكاملة
  /// اللي الشاشات بتقرا منها) و`request_rooms` (الصفوف اللي الستاف بيفلتر
  /// عليها وبيعلّق على كل وحدة فيها). زمان كانت بتتكتب في الأول بس، والستاف
  /// كان بيقرا من التاني — فطلب الفرش الكامل كان بيوصل الورشة من غير وحدات.
  ///
  /// المقاسات بتتكتب في `request_field_values` ومربوطة بصف الأوضة (`room_id`)،
  /// فأوضتين من نفس النوع ليهم صفين مستقلين، والأوضة اللي بتتشال بيتشال
  /// معاها مقاساتها (on delete cascade).
  Future<void> saveJourneyRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
  }) async {
    // نداء واحد: الدالة بتكتب requests.rooms + request_rooms +
    // request_field_values في ترانزاكشن واحدة وترجّع الصف المحفوظ.
    await _client.rpc<void>(
      'save_journey_rooms',
      params: {
        'p_request_id': requestId,
        'p_rooms': rooms,
        'p_category_id':
            categoryId == null || categoryId.isEmpty ? null : categoryId,
      },
    );
  }

  /// ملاحظة أوضة واحدة على صفها في request_rooms (الستاف بيقرا من هناك).
  Future<void> saveRoomNote(String requestId, int index, String note) async {
    final text = note.trim();
    await _client
        .from('request_rooms')
        .update({'notes_ar': text.isEmpty ? null : text})
        .eq('request_id', requestId)
        .eq('sort', index);
  }

  /// الأولويات والميزانية: بيتسألوا مرة واحدة على الطلب كله.
  Future<void> savePrioritiesAndBudget(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
  }) =>
      _client.from('requests').update({
        'priorities': priorities,
        'budget_band': budgetBand,
        'budget_min': budgetMin,
        'budget_max': budgetMax,
      }).eq('id', requestId);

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

  /// صفوف أوض الطلب (request_rooms): اسم القسم، ملاحظات كل أوضة، وجاهزية
  /// مكانها. ورقة «شارك طلبك» بتتبني من هنا — مش من `requests.fields`
  /// (العمود ده مش موجود أصلاً).
  Future<List<Map<String, dynamic>>> fetchRoomRows(String requestId) async {
    final rows = await _client
        .from('request_rooms')
        .select('id, request_id, category_id, room_key, sort, notes_ar, '
            'place_ready, categories(name_ar)')
        .eq('request_id', requestId)
        .order('sort');
    return [for (final r in rows) Map<String, dynamic>.from(r)];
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
        'الطلب ده مش موجود في حسابك. ارجع لطلباتي وجرّب تاني.',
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

/// الاختيارات الأربعة لجاهزية المكان، زي البريف. نفس القيم اللي في
/// request_rooms.place_ready check constraint.
const placeReadyValues = <String>{
  'ready',
  'finishing',
  'under_construction',
  'design_only',
};
