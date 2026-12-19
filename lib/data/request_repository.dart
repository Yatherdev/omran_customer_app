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
  ///
  /// [roomId]: صف الأوضة اللي الصورة بتتاعها. لو مش موجود بنجيبه من ترتيب
  /// الأوضة ([roomIndex]) وقت الرفع، فالصورة بتتعلق بمعرّف ثابت — والربط
  /// ما بيتغيّرش لو العميل رتّب الأوض بعد كده.
  Future<String> addPhoto({
    required String requestId,
    String? slotKey,
    required List<int> bytes,
    String kind = 'reference',
    String contentType = 'image/jpeg',
    String? note,
    int sort = 0,
    int roomIndex = 0,
    String? roomId,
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
    final resolvedRoomId = roomId ?? await _roomIdAt(requestId, roomIndex);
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
          if (resolvedRoomId != null) 'room_id': resolvedRoomId,
          'uploaded_by': userId,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// صف الأوضة اللي ترتيبها [index] في الطلب — null لو لسه ما اتحفظتش.
  Future<String?> _roomIdAt(String requestId, int index) async {
    final row = await _client
        .from('request_rooms')
        .select('id')
        .eq('request_id', requestId)
        .eq('sort', index)
        .maybeSingle();
    return row?['id'] as String?;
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

  /// draft -> submitted via the RPC (validates required slots, assigns expert).
  Future<Map<String, dynamic>> submit(String requestId) async {
    final res = await _client.rpc<Map<String, dynamic>>(
      'submit_request',
      params: {'p_request_id': requestId},
    );
    return res;
  }

  // journey (photos-first flow)

  /// Place screen fallback: readiness on the request itself, used only
  /// while the draft has no room row yet. Once a room exists the value
  /// travels inside the save_journey_rooms payload instead.
  Future<void> savePlaceReady(String requestId, String ready) =>
      _client
          .from('requests')
          .update({'place_ready': ready})
          .eq('id', requestId);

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
    List<String> removedRoomKeys = const <String>[],
  }) async {
    // نداء واحد: الدالة بتكتب requests.rooms + request_rooms +
    // request_field_values في ترانزاكشن واحدة وترجّع الصف المحفوظ.
    //
    // p_removed_room_ids بتتبعت دايمًا: الأوض اللي العميل شالها بإيده بس
    // هي اللي بتتمسح. لو مبعتناهاش الدالة بتحذف أي أوضة مش في الحمولة،
    // وأي حفظ ناقص بيضيّع أوض.
    final removedIds = removedRoomKeys.isEmpty
        ? const <String>[]
        : await _removedRoomIds(requestId, rooms);
    await _client.rpc<void>(
      'save_journey_rooms',
      params: {
        'p_request_id': requestId,
        'p_rooms': rooms,
        'p_category_id':
            categoryId == null || categoryId.isEmpty ? null : categoryId,
        'p_removed_room_ids': removedIds,
      },
    );
  }

  /// صفوف الأوض المحفوظة اللي بقت مش في الحمولة بعد شيل العميل.
  /// الربط بنفس قاعدة السيرفر: القسم + رقم تكراره في الحمولة.
  Future<List<String>> _removedRoomIds(
    String requestId,
    List<Map<String, dynamic>> rooms,
  ) async {
    final rows = await _client
        .from('request_rooms')
        .select('id, category_id, room_key')
        .eq('request_id', requestId);
    final kept = <String>{};
    final seen = <String, int>{};
    for (final room in rooms) {
      final cid = (room['category_id'] as String?)?.trim() ?? '';
      if (cid.isEmpty) continue;
      final n = seen[cid] ?? 0;
      seen[cid] = n + 1;
      kept.add('$cid|${n == 0 ? '' : '$cid#$n'}');
    }
    return <String>[
      for (final row in rows)
        if (!kept.contains('${row['category_id']}|${row['room_key']}'))
          row['id'] as String,
    ];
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

  // الخامات والألوان

  /// كتالوج الخامات: المصانع المفعّلة وألوانها.
  ///
  /// سياسات القاعدة بتخفي المصنع الموقوف وألوانه، فمفيش فلترة هنا. المصنع
  /// اللي مالوش ولا لون مفعّل بيتشال — مفيش حاجة العميل يختارها فيه.
  Future<List<MaterialManufacturer>> fetchMaterialCatalog() async {
    final makers = await _client
        .from('manufacturers')
        .select('id, name, kind')
        .order('name');
    if (makers.isEmpty) return const <MaterialManufacturer>[];
    final colors = await _client
        .from('material_colors')
        .select('id, manufacturer_id, code, name_ar, hex, '
            'swatch_image_path, thickness_mm, finish')
        .order('name_ar');
    final byMaker = <String, List<MaterialColorOption>>{};
    for (final row in colors) {
      final color =
          MaterialColorOption.fromJson(Map<String, dynamic>.from(row));
      byMaker.putIfAbsent(color.manufacturerId, () => <MaterialColorOption>[])
          .add(color);
    }
    return <MaterialManufacturer>[
      for (final row in makers)
        if ((byMaker[row['id']] ?? const <MaterialColorOption>[]).isNotEmpty)
          MaterialManufacturer(
            id: row['id'] as String,
            name: row['name'] as String? ?? '',
            kind: row['kind'] as String? ?? '',
            colors: byMaker[row['id']]!,
          ),
    ];
  }

  /// الاختيار المحفوظ لأوضة، عشان الشاشة ترجع على نفس اللون اللي اتحفظ.
  Future<MaterialChoice?> fetchMaterialChoice(
    String requestId,
    int roomIndex,
  ) async {
    final roomId = await _roomIdAt(requestId, roomIndex);
    if (roomId == null) return null;
    final row = await _client
        .from('request_material_choices')
        .select('id, request_id, manufacturer_id, color_id, sample_requested')
        .eq('request_id', requestId)
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return MaterialChoice(
      id: row['id'] as String,
      requestId: row['request_id'] as String,
      manufacturerId: row['manufacturer_id'] as String,
      colorId: row['color_id'] as String,
      sampleRequested: row['sample_requested'] as bool? ?? false,
    );
  }

  /// كل اختيارات الطلب — ورقة «راجع طلبك» بتعرض بيها الخامة لكل أوضة.
  Future<List<Map<String, dynamic>>> fetchMaterialChoices(
    String requestId,
  ) async {
    final rows = await _client
        .from('request_material_choices')
        .select('room_id, manufacturer_id, color_id, sample_requested')
        .eq('request_id', requestId);
    return [for (final r in rows) Map<String, dynamic>.from(r)];
  }

  /// اختيار الخامة واللون لأوضة واحدة.
  ///
  /// صف واحد لكل أوضة: بنحدّث الصف الموجود بدل ما نضيف صف تاني، عشان رجوع
  /// العميل للخطوة وتغيير اللون مايعملش صفوف مكررة. الجدول مالوش قيد فريد
  /// على (request_id, room_id)، فالتحديث بيتم بالمعرّف اللي بنقراه الأول.
  Future<void> saveMaterialChoice(
    String requestId,
    int roomIndex, {
    required String manufacturerId,
    required String colorId,
    required bool sampleRequested,
  }) async {
    final roomId = await _roomIdAt(requestId, roomIndex);
    final values = <String, dynamic>{
      'manufacturer_id': manufacturerId,
      'color_id': colorId,
      'sample_requested': sampleRequested,
    };
    final existing = await (roomId == null
            ? _client
                .from('request_material_choices')
                .select('id')
                .eq('request_id', requestId)
                .isFilter('room_id', null)
            : _client
                .from('request_material_choices')
                .select('id')
                .eq('request_id', requestId)
                .eq('room_id', roomId))
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (existing == null) {
      await _client.from('request_material_choices').insert({
        'request_id': requestId,
        if (roomId != null) 'room_id': roomId,
        ...values,
      });
      return;
    }
    await _client
        .from('request_material_choices')
        .update(values)
        .eq('id', existing['id'] as String);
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

/// اللي شاشة الخامات محتاجاه من البيانات، في واجهة واحدة.
///
/// الشاشة بتتكلم مع الواجهة دي بدل المستودع مباشرة، فالاختبار بيحط كتالوج
/// وهمي وبيتأكد إن الاختيار بيتحفظ من غير شبكة.
abstract class MaterialsStore {
  Future<List<MaterialManufacturer>> fetchMaterialCatalog();

  Future<MaterialChoice?> fetchMaterialChoice(String requestId, int roomIndex);

  Future<void> saveMaterialChoice(
    String requestId,
    int roomIndex, {
    required String manufacturerId,
    required String colorId,
    required bool sampleRequested,
  });
}

class RepositoryMaterialsStore implements MaterialsStore {
  RepositoryMaterialsStore(this._repo);

  final RequestRepository _repo;

  @override
  Future<List<MaterialManufacturer>> fetchMaterialCatalog() =>
      _repo.fetchMaterialCatalog();

  @override
  Future<MaterialChoice?> fetchMaterialChoice(String requestId, int roomIndex) =>
      _repo.fetchMaterialChoice(requestId, roomIndex);

  @override
  Future<void> saveMaterialChoice(
    String requestId,
    int roomIndex, {
    required String manufacturerId,
    required String colorId,
    required bool sampleRequested,
  }) =>
      _repo.saveMaterialChoice(
        requestId,
        roomIndex,
        manufacturerId: manufacturerId,
        colorId: colorId,
        sampleRequested: sampleRequested,
      );
}

final materialsStoreProvider = Provider<MaterialsStore>(
  (ref) => RepositoryMaterialsStore(ref.watch(requestRepositoryProvider)),
);

/// الاختيارات الأربعة لجاهزية المكان، زي البريف. نفس القيم اللي في
/// request_rooms.place_ready check constraint.
const placeReadyValues = <String>{
  'ready',
  'finishing',
  'under_construction',
  'design_only',
};
