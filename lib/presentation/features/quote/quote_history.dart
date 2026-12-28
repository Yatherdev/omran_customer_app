// سجل عروض الطلب: الصفوف اللي get_quote_history بيرجّعها، الفلتر اللي بيعدّ
// العروض مش النسخ، والبروفايدر اللي بيقراها.
// الودجتس المشتركة لشاشات العرض في quote_shared.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/quote_repository.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/json_num.dart';
import 'quote_shared.dart';

/// صف واحد من سجل عروض الطلب، زي ما `get_quote_history` بيرجعه.
class QuoteHistoryRow {
  const QuoteHistoryRow({
    required this.quoteId,
    required this.versionId,
    required this.offerNumber,
    required this.roomName,
    required this.versionNo,
    required this.status,
    required this.issuedAt,
    required this.validUntil,
    required this.total,
    required this.isCurrent,
    required this.cancelledReason,
    this.pricingConfidence,
  });

  /// العرض اللي النسخة دي بتاعته. الطلب ممكن يكون فيه عرض لكل أوضة،
  /// وكل عرض ليه نسخ — القايمة بتعدّ العروض مش النسخ.
  final String quoteId;
  final String versionId;
  final String offerNumber;
  final String roomName;
  final int versionNo;
  final String status;
  final DateTime? issuedAt;
  final String? validUntil;
  final double total;
  final bool isCurrent;
  final String? cancelledReason;

  /// «estimate» أو «confirmed» أو null — عرض تقديري وعرض مؤكد عرضين مختلفين،
  /// مش نسختين لبعض.
  final String? pricingConfidence;

  factory QuoteHistoryRow.fromJson(Map<String, dynamic> j) => QuoteHistoryRow(
        quoteId: j['quote_id'] as String? ?? '',
        versionId: j['version_id'] as String? ?? '',
        offerNumber: j['offer_number'] as String? ?? '',
        roomName: (j['room_name'] as String? ?? '').trim(),
        versionNo: asInt(j['version_no'], 1),
        status: j['status'] as String? ?? '',
        issuedAt: DateTime.tryParse(j['issued_at']?.toString() ?? ''),
        validUntil: j['valid_until']?.toString(),
        total: asDouble(j['total'], 0),
        isCurrent: j['is_current'] == true,
        cancelledReason: (j['cancelled_reason'] as String?)?.trim(),
        pricingConfidence:
            (j['pricing_confidence'] as String?)?.trim().isEmpty ?? true
                ? null
                : (j['pricing_confidence'] as String).trim(),
      );

  bool get isAccepted => status == 'accepted';

  bool get isExpired {
    if (status == 'expired') return true;
    final d = DateTime.tryParse(validUntil ?? '');
    if (d == null) return false;
    return DateTime.now().isAfter(DateTime(d.year, d.month, d.day, 23, 59));
  }

  bool get isClosed =>
      status == 'superseded' ||
      status == 'rejected' ||
      status == 'cancelled' ||
      isExpired;

  /// الحالة اللي العميل بيشوفها. العرض المعتمد بيفضل معتمد حتى لو التاريخ عدّى.
  String get statusAr {
    if (isAccepted) return 'معتمد';
    if (status == 'rejected') return 'مرفوض';
    if (status == 'superseded' || status == 'cancelled') return 'اتقفل';
    if (isExpired) return 'انتهى';
    return 'جديد';
  }

  /// نفس الحالة بلغة العميل. العربي هو نفسه statusAr.
  String statusLabel(AppLocalizations l10n) {
    if (isAccepted) return l10n.statusApproved;
    if (status == 'rejected') return l10n.statusRejected;
    if (status == 'superseded' || status == 'cancelled') return l10n.statusClosed;
    if (isExpired) return l10n.statusExpired;
    return l10n.statusNew;
  }

  QuoteChipTone get statusTone {
    if (isAccepted) return QuoteChipTone.approved;
    if (status == 'rejected') return QuoteChipTone.warn;
    if (isClosed) return QuoteChipTone.muted;
    return QuoteChipTone.ok;
  }
}

/// كل عروض طلب واحد. مقصورة على `request_id` بتاع الطلب، مفيش حاجة بتتقرا
/// من طلب تاني.
final quoteHistoryProvider = FutureProvider.autoDispose.family<List<QuoteHistoryRow>, String>((ref, requestId) async {
  final rows =
      await ref.watch(quoteRepositoryProvider).fetchQuoteHistory(requestId);
  return [
    for (final r in rows) QuoteHistoryRow.fromJson(r),
  ];
});

/// عروض الطلب: صف واحد لكل عرض — النسخة الحالية لو موجودة، وإلا أحدث نسخة.
/// `get_quote_history` بيرجّع كل النسخ، فمن غير الفلتر ده الطلب اللي اتعمل له
/// تعديل بيبان كأنه عروض كتير.
///
/// العرض بيتحدد بالغرفة **ونوع التسعير**: عرض تقديري وبعده عرض مؤكد عرضين
/// مختلفين مش نسختين، فكل واحد بياخد صف. نفس الغرفة ونفس النوع = نسخ،
/// وبيفضل منهم نسخة واحدة.
List<QuoteHistoryRow> offersOf(List<QuoteHistoryRow> rows) {
  final byQuote = <String, QuoteHistoryRow>{};
  for (final row in rows) {
    final base = row.quoteId.isEmpty ? row.versionId : row.quoteId;
    final key = '$base|${row.pricingConfidence ?? ''}';
    final current = byQuote[key];
    if (current == null) {
      byQuote[key] = row;
      continue;
    }
    if (row.isCurrent && !current.isCurrent) {
      byQuote[key] = row;
    } else if (row.isCurrent == current.isCurrent &&
        (row.issuedAt?.isAfter(current.issuedAt ?? DateTime(0)) ?? false)) {
      byQuote[key] = row;
    }
  }
  return byQuote.values.toList();
}
