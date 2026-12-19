import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';

/// Saved delivery address (max 5, one default - enforced in the UI and
/// by convention; the DB allows the rows, the app owns the limit).
class CustomerAddress {
  const CustomerAddress({
    required this.id,
    required this.label,
    required this.city,
    required this.street,
    this.landmark,
    required this.isDefault,
  });

  final String id;
  final String label;
  final String city;
  final String street;
  final String? landmark;
  final bool isDefault;

  factory CustomerAddress.fromJson(Map<String, dynamic> j) =>
      CustomerAddress(
        id: j['id'] as String,
        label: j['label'] as String? ?? 'البيت',
        city: j['city'] as String? ?? '',
        street: j['street'] as String? ?? '',
        landmark: j['landmark'] as String?,
        isDefault: j['is_default'] as bool? ?? false,
      );
}

class Warranty {
  const Warranty({
    required this.id,
    required this.productName,
    this.orderRef,
    this.purchasedAt,
    this.expiresAt,
  });

  final String id;
  final String productName;
  final String? orderRef;
  final String? purchasedAt;
  final String? expiresAt;

  bool get isActive =>
      expiresAt != null && DateTime.tryParse(expiresAt!)?.isAfter(
            DateTime.now(),
          ) ==
          true;

  factory Warranty.fromJson(Map<String, dynamic> j) => Warranty(
        id: j['id'] as String,
        productName: j['product_name'] as String? ?? '',
        orderRef: j['order_ref'] as String?,
        purchasedAt: j['purchased_at'] as String?,
        expiresAt: j['expires_at'] as String?,
      );
}

/// Everything the حسابي tab needs that is not auth/profile itself.
class AccountRepository {
  AccountRepository(this._client);

  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  // -- addresses ---------------------------------------------------------

  Future<List<CustomerAddress>> fetchAddresses() async {
    final rows = await _client
        .from('customer_addresses')
        .select('id, label, city, street, landmark, is_default, sort')
        .eq('customer_id', _uid)
        .order('is_default', ascending: false)
        .order('sort');
    return [for (final r in rows) CustomerAddress.fromJson(r)];
  }

  Future<void> saveAddress(CustomerAddress? existing, {
    required String label,
    required String city,
    required String street,
    String? landmark,
    required bool isDefault,
  }) async {
    if (isDefault) {
      await _client
          .from('customer_addresses')
          .update({'is_default': false})
          .eq('customer_id', _uid)
          .eq('is_default', true);
    }
    final row = {
      'customer_id': _uid,
      'label': label,
      'city': city,
      'street': street,
      'landmark': landmark,
      'is_default': isDefault,
    };
    if (existing == null) {
      await _client.from('customer_addresses').insert(row);
    } else {
      await _client
          .from('customer_addresses')
          .update(row)
          .eq('id', existing.id);
    }
  }

  Future<void> deleteAddress(String id) async {
    await _client.from('customer_addresses').delete().eq('id', id);
    // Promote the next address if the default was removed.
    final rest = await fetchAddresses();
    if (rest.isNotEmpty && !rest.any((a) => a.isDefault)) {
      await _client
          .from('customer_addresses')
          .update({'is_default': true})
          .eq('id', rest.first.id);
    }
  }

  // -- warranties ----------------------------------------------------------

  Future<List<Warranty>> fetchWarranties() async {
    final rows = await _client
        .from('warranties')
        .select('id, product_name, order_ref, purchased_at, expires_at')
        .eq('customer_id', _uid)
        .order('expires_at', ascending: true);
    return [for (final r in rows) Warranty.fromJson(r)];
  }

  // -- complaints ----------------------------------------------------------

  /// Uploads one complaint photo to complaint-media; returns the storage
  /// path stored in complaints.photo_paths.
  ///
  /// الشكوى مش مربوطة بطلب، فمسار request-media كان بيخلي سياسة الـRLS
  /// تحوّل كلمة «complaints» لـuuid وترمي 22P02. الـbucket ده مساره بيبدأ
  /// بـ`<uid>/` والسياسة بتقارن نص بنص.
  /// الـbucket اللي صور الشكاوى بتترفع فيه.
  static const String complaintPhotoBucket = 'complaint-media';

  /// مسار صورة شكوى: لازم يبدأ بـ<uid>/ عشان سياسة الـbucket تقبله.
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

  /// Deletes the auth user; throws AuthException('open_orders') when the
  /// customer still has a non-terminal request.
  Future<void> deleteAccount() =>
      _client.rpc<void>('delete_my_account');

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

  /// يعلّم إشعارات كمقروءة («mark_notifications_read»).
  Future<void> markNotificationsRead(List<int> ids) =>
      _client.rpc<int>('mark_notifications_read', params: {'p_ids': ids});
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(supabaseClientProvider)),
);
