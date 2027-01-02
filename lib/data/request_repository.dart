import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'models.dart';

class RequestRepository {
  RequestRepository(this._client);

  final SupabaseClient _client;
  static const _uuid = Uuid();

  SupabaseClient get client => _client;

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

  Future<List<Map<String, dynamic>>> fetchMyRequests() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    return _client
        .from('requests')
        .select('id, status, draft, category_id, work_type, work_subtype, '
            'rejection_reason, created_at, order_number, '
            'categories(name_ar)')
        .eq('customer_id', userId)
        .order('created_at', ascending: false);
  }

  Future<List<RequestPhoto>> fetchPhotos(String requestId) async {
    final rows = await _client
        .from('request_photos')
        .select('id, request_id, slot_key, kind, storage_path, thumb_path, note, sort, created_at, room_index, room_id')
        .eq('request_id', requestId)
        .order('sort')
        .order('created_at');
    return [for (final r in rows) RequestPhoto.fromJson(r)];
  }

  Future<RequestPhoto> addPhoto({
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
    String? folder,
    bool linkRoom = true,
  }) async {
    final userId = _client.auth.currentUser?.id;
    final photoId = _uuid.v4();
    // فولدر لوحده للنوع اللي مش تابع لأوضة (زي صور المكان)، عشان ملفات الأوض
    // تفضل في مكانها ومتتلخبطش معاها في الستوريج.
    final path = folder == null || folder.isEmpty
        ? '$requestId/$photoId.$ext'
        : '$requestId/$folder/$photoId.$ext';
    await _client.storage.from('request-media').uploadBinary(
      path,
      Uint8List.fromList(bytes),
      fileOptions: FileOptions(contentType: contentType),
    );
    final resolvedRoomId =
        linkRoom ? (roomId ?? await _roomIdAt(requestId, roomIndex)) : null;
    final row = await _client
        .from('request_photos')
        .insert({
          'request_id': requestId,
          'slot_key': slotKey,
          'kind': kind,
          'storage_path': path,
          'note': note,
          'sort': sort,
          'room_index': linkRoom ? roomIndex : 0,
          if (resolvedRoomId != null) 'room_id': resolvedRoomId,
          'uploaded_by': userId,
        })
        .select('id, request_id, slot_key, kind, storage_path, thumb_path, '
            'note, sort, room_index')
        .single();
    return RequestPhoto.fromJson(row);
  }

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

  /// إلغاء طلب لسه قبل التعاقد — والمسودة بتتلغي بنفس النداء.
  ///
  /// مفيش خطوة تانية بعد النداء: `cancel_request` بتحطّ الحالة cancelled،
  /// والقايمة بتعرف إن الصف خرج من المسودات من حالته (شوف [inRequestsTab]).
  /// قبل كده كان فيه update تاني بيمسح `draft`، ولو الخطوة دي فشلت بعد ما
  /// النداء نجح كانت المسودة تفضل ظاهرة في تاب «المسودات» والعميل شايفها
  /// ملغية.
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

  Future<Map<String, dynamic>> submit(String requestId) async {
    final res = await _client.rpc<Map<String, dynamic>>(
      'submit_request',
      params: {'p_request_id': requestId},
    );
    return res;
  }

  Future<void> saveJourneyRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) async {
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

  Future<void> savePrioritiesAndBudget(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
  }) =>
      _client.from('requests').update({
        'priorities': priorities,
        'budget_band': budgetBand,
        'budget_min': budgetMin,
        'budget_max': budgetMax,
        'finish_time': finishTime,
      }).eq('id', requestId);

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

class SubmitRequestException implements Exception {
  const SubmitRequestException(this.code, this.messageAr);

  final String code;

  final String messageAr;

  /// الرسالة بلغة الشاشة. الإنجليزي متكتب هنا جنب العربي.
  String messageFor({required bool isArabic}) => isArabic ? messageAr : _messageEn;

  String get _messageEn => switch (code) {
    'request_already_submitted' => 'This request has already been sent.',
    'category_required' => 'Pick the section first, then send the request.',
    'rooms_required' =>
      'A request needs at least one room. Start from the photos.',
    'not_owner' =>
      'This request is not in your account. Go back to my requests and try again.',
    _ => 'We cannot send it right now. Check your connection and try again.',
  };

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
    if (text.contains('rooms_required')) {
      return const SubmitRequestException(
        'rooms_required',
        'الطلب محتاج أوضة واحدة على الأقل. ابدأ من الصور.',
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
      'مش قادرين نبعت، اتأكد من النت وجرّب تاني.',
    );
  }

  bool get alreadySent => code == 'request_already_submitted';
}

final requestRepositoryProvider = Provider<RequestRepository>(
  (ref) => RequestRepository(ref.watch(supabaseClientProvider)),
);

const placeReadyValues = <String>{
  'ready',
  'finishing',
  'under_construction',
  'design_only',
};

/// حالة الطلب بس — الطلب المتسلّم مش محتاج شريط مدة، محتاج يقول اتسلّم إمتى.
final requestStatusProvider = FutureProvider.autoDispose
    .family<String, String>((ref, id) async {
      final row = await ref.watch(requestRepositoryProvider).fetchRequest(id);
      return (row?['status'] as String?) ?? '';
    });
