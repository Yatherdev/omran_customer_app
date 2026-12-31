import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';

/// Saved delivery address (max 5, one default - enforced in the UI and
/// by convention; the DB allows the rows, the app owns the limit).
/// Everything the حسابي tab needs that is not auth/profile itself.
class AccountRepository {
  AccountRepository(this._client);

  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  // -- complaints ----------------------------------------------------------

  /// Uploads one complaint photo to complaint-media; returns the storage
  /// path stored in complaints.photo_paths.
  ///
  /// الشكوى مش مربوطة بطلب، فمسار request-media كان بيخلي سياسة الـRLS
  /// تحوّل كلمة «complaints» لـuuid وترمي 22P02. الـbucket ده مساره بيبدأ
  /// بـ`<uid>/` والسياسة بتقارن نص بنص.
  /// الـbucket اللي صور الشكاوى بتترفع فيه.
  static const String complaintPhotoBucket = 'complaint-media';

  /// مسار صورة شكوى: لازم يبدأ بـ`<uid>/` عشان سياسة الـbucket تقبله.
  @visibleForTesting
  static String complaintPhotoPath(String uid) =>
      '$uid/${const Uuid().v4()}.jpg';

  Future<String> uploadComplaintPhoto(List<int> bytes) async {
    final path = complaintPhotoPath(_uid);
    await _client.storage.from(complaintPhotoBucket).uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  /// kind comes from the fixed complaint-type list; photos are storage
  /// paths under the request-media bucket uploaded by the caller.
  /// Returns the ticket number (TK-XXXX).
  Future<String?> submitComplaint({
    required String kind,
    String? orderNumber,
    String? requestId,
    required String description,
    List<String> photoPaths = const [],
  }) async {
    final rows = await _client
        .from('complaints')
        .insert({
          'customer_id': _uid,
          'kind': kind,
          'order_number': orderNumber,
          'request_id': requestId,
          'description': description,
          'photo_paths': photoPaths,
        })
        .select('ticket_no')
        .single();
    return rows['ticket_no'] as String?;
  }

  /// Customer's complaints via my_complaints() (3-day auto-close applied).
  Future<List<Map<String, dynamic>>> fetchMyComplaints() async {
    final res = await _client.rpc<List<dynamic>>('my_complaints');
    return [
      for (final r in res.cast<Map<String, dynamic>>()) r
    ];
  }

  /// Customer confirms closure (p_confirm=true) or reopens a resolved
  /// complaint (p_confirm=false) — resolved only.
  Future<void> respondToComplaint(String id, bool confirm) =>
      _client.rpc('respond_to_complaint',
          params: {'p_complaint_id': id, 'p_confirm': confirm});

  // -- config / account ----------------------------------------------------

  /// workshop_phone from app_config (واتساب / اتصل بينا rows).
  Future<String?> fetchWorkshopPhone() async {
    final row = await _client
        .from('app_config')
        .select('value')
        .eq('key', 'workshop_phone')
        .maybeSingle();
    final v = row?['value'];
    if (v is String) return v.isEmpty ? null : v;
    return null;
  }

  /// الرقم التاني للورشة من app_config.workshop_phone_2 (اتصل بينا — الرقم التاني).
  Future<String> fetchWorkshopPhone2() async {
    final row = await _client
        .from('app_config')
        .select('value')
        .eq('key', 'workshop_phone_2')
        .maybeSingle();
    final v = row?['value'];
    return v is String ? v : '';
  }

  /// حذف الحساب بيمشي على الدالة `delete-account`: بتمسح ملفات العميل من
  /// التخزين الأول، وبعدين بتنضّف السجلات وتحذف الهوية.
  /// بترمي [AccountDeletionException] برسالة تتعرض للعميل على طول.
  Future<void> deleteAccount() async {
    try {
      await _client.functions.invoke('delete-account');
    } on FunctionException catch (e) {
      throw AccountDeletionException(
        deletionMessage(e),
        messageEn: deletionMessage(e, isArabic: false),
      );
    } catch (e) {
      throw const AccountDeletionException(
        'مش قادرين نحذف الحساب دلوقتي، جرّب تاني.',
        messageEn: 'We cannot delete the account right now. Try again.',
      );
    }
  }

  // -- notifications -----------------------------------------------------

  /// أحدث ١٠٠ إشعار للمستخدم الحالي (RLS: صفوفه بس).
  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return const [];
    final rows = await _client
        .from('notifications')
        .select('id, type, payload, read_at, created_at')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    return [
      for (final r in rows as List) Map<String, dynamic>.from(r as Map),
    ];
  }

  /// عدد الإشعارات اللي لسه مقروءتش — الرقم اللي على الجرس.
  ///
  /// العدّ بيحصل في السيرفر: `count=exact` على `read_at is null`، والرقم
  /// بيرجع في هيدر Content-Range مش في صفوف. الـ`limit(1)` بيخلي اللي
  /// بيعدّي على السلك صف واحد على الأكتر، والعدّ نفسه مش بيتأثر بالـlimit
  /// (الـcount بيهتم بالفلاتر بس). قبل كده كان بينزّل آخر ١٠٠ إشعار
  /// بكل حمولتها ويعدّهم في التطبيق عشان رقم واحد.
  Future<int> countUnreadNotifications() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return 0;
    final res = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', uid)
        .isFilter('read_at', null)
        .limit(1)
        .count(CountOption.exact);
    return res.count;
  }

  /// يعلّم إشعارات كمقروءة («mark_notifications_read»).
  Future<void> markNotificationsRead(List<int> ids) =>
      _client.rpc<int>('mark_notifications_read', params: {'p_ids': ids});
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(supabaseClientProvider)),
);

/// رسالة الحذف اللي بتتعرض للعميل. بترجّع نص عربي مفهوم لكل حالة معروفة،
/// وأي حاجة تانية بتاخد رسالة عامة.
String deletionMessage(FunctionException e, {bool isArabic = true}) {
  final body = e.details;
  final code = body is Map ? (body['error'] as String? ?? '') : '';
  if (code.contains('open_orders')) {
    return isArabic
        ? 'عندك طلب لسه شغال. الحساب بيتحذف بعد ما كل طلباتك تتقفل أو تتلغي.'
        : 'You still have an open request. The account is deleted after all '
            'your requests are closed or cancelled.';
  }
  if (code.contains('storage_failed')) {
    return isArabic
        ? 'مش قادرين نمسح ملفاتك دلوقتي. حسابك زي ما هو، جرّب تاني بعد شوية.'
        : 'We cannot delete your files right now. Your account is unchanged; '
            'try again in a moment.';
  }
  if (code.contains('not_signed_in')) {
    return isArabic
        ? 'لازم تسجل دخول تاني وبعدين تحذف الحساب.'
        : 'Sign in again and then delete the account.';
  }
  return isArabic
      ? 'مش قادرين نحذف الحساب دلوقتي، جرّب تاني.'
      : 'We cannot delete the account right now. Try again.';
}

/// فشل حذف الحساب برسالة صالحة للعرض.
class AccountDeletionException implements Exception {
  const AccountDeletionException(this.message, {String? messageEn})
    : _messageEn = messageEn;
  final String message;
  final String? _messageEn;

  /// الرسالة بلغة الشاشة؛ الإنجليزي لو متبعت، وإلا العربي.
  String messageFor({required bool isArabic}) =>
      isArabic ? message : (_messageEn ?? message);
  @override
  String toString() => message;
}
