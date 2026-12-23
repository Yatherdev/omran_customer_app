import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../data/payment_repository.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_history.dart';

// S1: عرض السعر — بيانات العرض اللي كل شاشات العرض بتقراها.
// الشاشة نفسها في quote_view_screen.dart.

class QuoteViewData {
  const QuoteViewData({
    required this.doc,
    required this.snapshot,
    required this.index,
    required this.count,
  });

  final QuoteDocumentData doc;

  /// Same payload, in the shape the existing confirmation sheet expects.
  final QuoteSnapshot snapshot;

  /// «٢ من ٢» — this offer's position among the order's issued offers.
  final int index;
  final int count;
}

final quoteViewProvider = FutureProvider.autoDispose.family<QuoteViewData, String>((ref, versionId) async {
  final view =
      await ref.watch(quoteRepositoryProvider).fetchQuoteView(versionId);
  final raw = view.raw;

  // The سجل: every issued offer of the same order, newest first.
  final history = view.history;

  final doc =
      QuoteDocumentData.fromApi(raw, history, issuerName: view.issuer);

  // Position among the order's issued OFFERS, in the same order the offers
  // list shows them (newest first, one row per quote, drafts never counted).
  final historyRows = [
    for (final h in history)
      QuoteHistoryRow.fromJson(Map<String, dynamic>.from(h as Map)),
  ];
  final offers = offersOf(historyRows);
  String? thisOffer;
  for (final row in historyRows) {
    if (row.versionId == versionId) {
      thisOffer = row.quoteId;
      break;
    }
  }
  var pos = thisOffer == null
      ? -1
      : offers.indexWhere((o) => o.quoteId == thisOffer);
  if (pos < 0) pos = offers.indexWhere((o) => o.versionId == versionId);
  final index = pos < 0 ? 1 : pos + 1;
  final count = offers.isEmpty ? 1 : offers.length;

  return QuoteViewData(
    doc: doc,
    snapshot: PaymentRepository.snapshotFromJson(raw),
    index: index,
    count: count,
  );
});

/// كل عروض الطلب — نسخة حالية لكل عرض، بترتيب العرض اللي العميل بيشوفه.
/// السحب بين العروض بيتبني على القايمة دي.
final quoteOffersProvider = FutureProvider.autoDispose.family<List<QuoteHistoryRow>, String>(
    (ref, versionId) async {
  var history = const <dynamic>[];
  try {
    final view =
        await ref.watch(quoteRepositoryProvider).fetchQuoteView(versionId);
    history = view.history;
  } catch (e) {
    // السجل مش حرج: لو فشل بنعرض العرض اللي اتفتح لوحده.
    logError('quote_view_screen.offers', e);
  }
  final rows = <QuoteHistoryRow>[
    for (final h in history)
      QuoteHistoryRow.fromJson(Map<String, dynamic>.from(h as Map)),
  ];
  final offers = offersOf(rows);
  if (offers.isNotEmpty) return offers;
  // مفيش سجل (عرض واحد أو داتا قديمة): العرض اللي اتفتح هو الصفحة الوحيدة.
  return <QuoteHistoryRow>[
    QuoteHistoryRow(
      quoteId: '',
      versionId: versionId,
      offerNumber: '',
      roomName: '',
      versionNo: 1,
      status: '',
      issuedAt: null,
      validUntil: null,
      total: 0,
      isCurrent: true,
      cancelledReason: null,
    ),
  ];
});
