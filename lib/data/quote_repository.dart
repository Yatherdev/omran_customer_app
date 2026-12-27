import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/error_log.dart';
import 'auth_repository.dart';
import 'models.dart';
import '../core/json_num.dart';

/// Quotes, verification and contracts for the customer app.
/// Status changes go through RPCs only (quote_respond) - same pattern as submit_request.
class QuoteRepository {
  QuoteRepository(this._client);

  final SupabaseClient _client;

  /// Quote + current sent version + items + latest check reasons
  /// for one request. Returns null when no quote exists yet.
  Future<({QuoteVersion version, String status})?> fetchQuoteForRequest(
    String requestId,
  ) async {
    // A request can carry several quotes — one per room (a full-furnishing
    // order gets one per room). Never assume a single row here.
    final quotes = await _client
        .from('quotes')
        .select('id, current_version_id, created_at')
        .eq('request_id', requestId)
        .order('created_at');
    if (quotes.isEmpty) return null;

    final versionIds = <String>[
      for (final q in quotes)
        if (q['current_version_id'] != null) q['current_version_id'] as String,
    ];
    if (versionIds.isEmpty) return null;

    // Prefer the accepted offer; otherwise the newest current version.
    final statuses = await _client
        .from('quote_versions')
        .select('id, status')
        .inFilter('id', versionIds);
    String? acceptedId;
    for (final s in statuses) {
      if (s['status'] == 'accepted') acceptedId = s['id'] as String;
    }
    final versionId = acceptedId ?? versionIds.last;

    final v = await _client
        .from('quote_versions')
        .select('*, quote_items(*)')
        .eq('id', versionId)
        .maybeSingle();
    if (v == null) return null;

    final rawItems = (v['quote_items'] as List?) ?? const [];
    final itemIds = [
      for (final i in rawItems) i['id'] as String,
    ];

    // Latest availability/feasibility check per item (history is
    // insert-only, newest row wins).
    final availReasons = <String, String>{};
    final feasReasons = <String, String>{};
    if (itemIds.isNotEmpty) {
      final avail = await _client
          .from('availability_checks')
          .select('quote_item_id, reason, checked_at')
          .inFilter('quote_item_id', itemIds)
          .order('checked_at', ascending: false);
      for (final r in avail) {
        final id = r['quote_item_id'] as String;
        availReasons.putIfAbsent(id, () => r['reason'] as String? ?? '');
      }
      final feas = await _client
          .from('feasibility_checks')
          .select('quote_item_id, reason, checked_at')
          .inFilter('quote_item_id', itemIds)
          .order('checked_at', ascending: false);
      for (final r in feas) {
        final id = r['quote_item_id'] as String;
        feasReasons.putIfAbsent(id, () => r['reason'] as String? ?? '');
      }
    }

    final items = [
      for (final i in rawItems)
        QuoteItem(
          id: i['id'] as String,
          kind: i['kind'] as String? ?? 'other',
          title: i['title'] as String? ?? '',
          spec: (i['spec'] as Map?)?.cast<String, dynamic>() ?? const {},
          qty: asDouble(i['qty'], 1),
          unit: i['unit'] as String?,
          unitPrice: asDouble(i['unit_price'], 0),
          lineTotal: asDouble(i['line_total'], 0),
          availabilityStatus: i['availability_status'] as String?,
          feasibilityStatus: i['feasibility_status'] as String?,
          availabilityReason: availReasons[i['id']],
          feasibilityReason: feasReasons[i['id']],
          sort: asInt(i['sort'], 0),
        ),
    ]..sort((a, b) => a.sort.compareTo(b.sort));

    return (
      version: QuoteVersion(
        id: v['id'] as String,
        versionNo: asInt(v['version_no'], 1),
        status: v['status'] as String? ?? 'draft',
        validUntil: v['valid_until'] as String?,
        paymentTerms: v['payment_terms'] as String?,
        warrantyTerms: v['warranty_terms'] as String?,
        subtotal: asDouble(v['subtotal'], 0),
        transport: asDouble(v['transport'], 0),
        installation: asDouble(v['installation'], 0),
        total: asDouble(v['total'], 0),
        customerResponse: v['customer_response'] as String?,
        items: items,
      ),
      status: v['status'] as String? ?? 'draft',
    );
  }

  /// accept | reject | ask_change.
  ///
  /// `reason` بيتبعت مع الحركة نفسها: سبب طلب التعديل بيتخزن في نفس
  /// العملية بدل ما يتبعت كرسالة شات ممكن تفشل لوحدها.
  Future<void> respondToQuote(
    String versionId,
    String action, {
    String? reason,
  }) async {
    await _client.rpc<void>(
      'quote_respond',
      params: {
        'p_version_id': versionId,
        'p_action': action,
        if (reason != null) 'p_reason': reason,
      },
    );
  }




  /// Photos of a request that carry expert annotations.
  /// الدبابيس بتتقري من request_photo_annotations (العميل بيشوف
  /// المُرسل بس) — عمود annotations نفسه مش متاح للقراءة المباشرة.
  Future<List<({RequestPhoto photo, List<PhotoAnnotation> notes})>>
      fetchAnnotatedPhotos(String requestId) async {
    final pins = await _client.rpc<dynamic>(
      'request_photo_annotations',
      params: {'p_request_id': requestId},
    );
    // photo_id → pins, للصور اللي فيها دبابيس مرسلة فعلاً.
    final byPhoto = <String, List<PhotoAnnotation>>{};
    for (final row in (pins as List? ?? const [])) {
      final m = Map<String, dynamic>.from(row as Map);
      final annotations = [
        for (final a in (m['annotations'] as List? ?? const []))
          PhotoAnnotation.fromJson((a as Map).cast<String, dynamic>()),
      ];
      if (annotations.isNotEmpty && m['photo_id'] is String) {
        byPhoto[m['photo_id'] as String] = annotations;
      }
    }
    if (byPhoto.isEmpty) return const [];
    final rows = await _client
        .from('request_photos')
        .select(
            'id, request_id, slot_key, kind, storage_path, thumb_path, note, sort, created_at, room_index')
        .eq('request_id', requestId)
        .inFilter('id', byPhoto.keys.toList())
        .order('created_at');
    return [
      for (final r in rows)
        if (byPhoto[r['id'] as String] != null)
          (
            photo: RequestPhoto.fromJson(r),
            notes: byPhoto[r['id'] as String]!,
          ),
    ];
  }

  /// Customer reply to one expert note.
  Future<void> replyToAnnotation(
    String photoId,
    String noteId,
    String reply,
  ) async {
    await _client.rpc<void>(
      'reply_photo_annotation',
      params: {
        'p_photo_id': photoId,
        'p_note_id': noteId,
        'p_reply': reply,
      },
    );
  }
  /// سجل عروض طلب واحد — كل النسخ، الأحدث أولاً («get_quote_history»).
  Future<List<Map<String, dynamic>>> fetchQuoteHistory(
      String requestId) async {
    final rows = await _client.rpc<dynamic>(
        'get_quote_history',
        params: {'p_request_id': requestId});
    return [
      for (final r in (rows as List? ?? const []))
        Map<String, dynamic>.from(r as Map),
    ];
  }

  /// باكدج شاشة العرض: النسخة + اسم المصدِر + سجل طلبها.
  /// اسم المصدِر نداء محروس — لو فشل بيرجع فاضي مش بيكسر الشاشة.
  Future<
      ({
        Map<String, dynamic> raw,
        String issuer,
        List<Map<String, dynamic>> history,
      })> fetchQuoteView(String versionId) async {
    final raw = Map<String, dynamic>.from(
      await _client.rpc<dynamic>('get_quote', params: {
        'p_version_id': versionId,
      }) as Map,
    );

    var issuer = '';
    try {
      issuer = (await _client.rpc<dynamic>('get_quote_issuer', params: {
            'p_version_id': versionId,
          })) as String? ??
          '';
    } catch (e) {
      // الهيدر بيفضل من غير اسم الورشة، لكن الفشل لازم يبان في السجل.
      logError('quote_repository.get_quote_issuer', e);
      issuer = '';
    }

    final historyRows = await _client.rpc<dynamic>(
        'get_quote_history',
        params: {'p_request_id': raw['request_id']});
    final history = [
      for (final h in (historyRows as List? ?? const []))
        Map<String, dynamic>.from(h as Map),
    ];
    return (raw: raw, issuer: issuer, history: history);
  }
}

final quoteRepositoryProvider = Provider<QuoteRepository>(
  (ref) => QuoteRepository(ref.watch(supabaseClientProvider)),
);
