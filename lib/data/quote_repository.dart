import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Quotes, verification and contracts for the customer app.
/// Status changes go through RPCs only (quote_respond,
/// request_verification, contract_approve) - same pattern as submit_request.
class QuoteRepository {
  QuoteRepository(this._client);

  final SupabaseClient _client;

  /// Quote + current sent version + items + latest check reasons
  /// for one request. Returns null when no quote exists yet.
  Future<({QuoteVersion version, String status})?> fetchQuoteForRequest(
    String requestId,
  ) async {
    final quote = await _client
        .from('quotes')
        .select('id, current_version_id')
        .eq('request_id', requestId)
        .maybeSingle();
    if (quote == null) return null;

    final versionId = quote['current_version_id'] as String?;
    if (versionId == null) return null;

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
          qty: (i['qty'] as num?)?.toDouble() ?? 1,
          unit: i['unit'] as String?,
          unitPrice: (i['unit_price'] as num?)?.toDouble() ?? 0,
          lineTotal: (i['line_total'] as num?)?.toDouble() ?? 0,
          availabilityStatus: i['availability_status'] as String?,
          feasibilityStatus: i['feasibility_status'] as String?,
          availabilityReason: availReasons[i['id']],
          feasibilityReason: feasReasons[i['id']],
          sort: i['sort'] as int? ?? 0,
        ),
    ]..sort((a, b) => a.sort.compareTo(b.sort));

    return (
      version: QuoteVersion(
        id: v['id'] as String,
        versionNo: v['version_no'] as int? ?? 1,
        status: v['status'] as String? ?? 'draft',
        validUntil: v['valid_until'] as String?,
        paymentTerms: v['payment_terms'] as String?,
        warrantyTerms: v['warranty_terms'] as String?,
        subtotal: (v['subtotal'] as num?)?.toDouble() ?? 0,
        transport: (v['transport'] as num?)?.toDouble() ?? 0,
        installation: (v['installation'] as num?)?.toDouble() ?? 0,
        total: (v['total'] as num?)?.toDouble() ?? 0,
        customerResponse: v['customer_response'] as String?,
        items: items,
      ),
      status: v['status'] as String? ?? 'draft',
    );
  }

  /// C7 actions: accept | reject | ask_change.
  Future<void> respondToQuote(String versionId, String action) async {
    await _client.rpc<void>(
      'quote_respond',
      params: {'p_version_id': versionId, 'p_action': action},
    );
  }

  /// C8 button: «طلب التأكد النهائي» - does not book or contract.
  Future<void> requestVerification(String versionId) async {
    await _client.rpc<void>(
      'request_verification',
      params: {'p_version_id': versionId},
    );
  }

  /// Latest contract for a request, if any.
  Future<Contract?> fetchContractForRequest(String requestId) async {
    final rows = await _client
        .from('contracts')
        .select('id, quote_version_id, status, approval_method, approved_at, frozen, quote_versions!inner(quote_id, quotes!inner(request_id))')
        .eq('quote_versions.quotes.request_id', requestId)
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return Contract(
      id: r['id'] as String,
      quoteVersionId: r['quote_version_id'] as String,
      status: r['status'] as String? ?? 'draft',
      approvalMethod: r['approval_method'] as String?,
      approvedAt: r['approved_at'] as String?,
      frozen: r['frozen'] as bool? ?? false,
    );
  }

  /// C12 approve. The Edge Function wrapper will add OTP re-verification
  /// before release; this calls the backend rule directly for now.
  Future<void> approveContract(String contractId) async {
    await _client.rpc<void>(
      'contract_approve',
      params: {'p_contract_id': contractId},
    );
  }

  /// Photos of a request that carry expert annotations (C18).
  Future<List<({RequestPhoto photo, List<PhotoAnnotation> notes})>>
      fetchAnnotatedPhotos(String requestId) async {
    final rows = await _client
        .from('request_photos')
        .select('id, request_id, slot_key, kind, storage_path, thumb_path, note, annotations, sort, created_at')
        .eq('request_id', requestId)
        .neq('annotations', '[]')
        .order('created_at');
    return [
      for (final r in rows)
        (
          photo: RequestPhoto.fromJson(r),
          notes: [
            for (final a in (r['annotations'] as List? ?? const []))
              PhotoAnnotation.fromJson((a as Map).cast<String, dynamic>()),
          ],
        ),
    ];
  }

  /// Customer reply to one expert note (C18).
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
}

final quoteRepositoryProvider = Provider<QuoteRepository>(
  (ref) => QuoteRepository(ref.watch(supabaseClientProvider)),
);
