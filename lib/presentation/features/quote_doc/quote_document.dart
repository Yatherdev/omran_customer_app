import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import 'quote_palette.dart';
import '../../../core/theme/theme.dart';

export 'quote_palette.dart';

part 'quote_document_sections_a.dart';
part 'quote_document_sections_b.dart';

// ---------------------------------------------------------------------------
// THE quote document.
//
// This file is the single source of truth for the quote sheet: the customer
// screen renders it, and the PDF export rasterises this exact widget. There is
// no second layout anywhere — if the sheet changes, it changes here once.
//
// Nothing in this file computes money. Every number arrives from the database
// (get_quote / get_quote_history). The only arithmetic allowed is formatting.
// ---------------------------------------------------------------------------

// --- prepared switch, not applied ----------------------------------------
//
// Ahmed has not decided whether the Latin material codes (AL-07, GR-04 …) stay
// on the document. Flip this to false and the «الكود» column disappears from
// الخامات المستخدمة, leaving الخامة and النوع. Nothing else changes.
// Left at true so the render matches the approved sheet until he answers.
const bool kShowMaterialCodes = true;

// --- numbers, Arabic-Indic, formatted once -------------------------------

const String _kThousands = '٬';
const String _kDecimal = '٫';

String _groupAr(String intPart) {
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(_kThousands);
    buf.write(intPart[i]);
  }
  return buf.toString();
}

/// 62000 -> «٦٢٬٠٠٠». No currency, no decimals unless asked.
String quoteNumAr(num? n, {int decimals = 0}) {
  if (n == null) return '—';
  var s = n.toStringAsFixed(decimals);
  final dot = s.indexOf('.');
  final intPart = dot < 0 ? s : s.substring(0, dot);
  final frac = dot < 0 ? '' : s.substring(dot + 1);
  var out = _groupAr(intPart);
  if (frac.isNotEmpty) out += _kDecimal + frac;
  return toArabicDigits(out);
}

/// 62000 -> «٦٢٬٠٠٠ ج.م». The ONLY place the currency is appended.
/// (The staff app's staffMoneyAr appends «ج.م» twice — do not copy it here.)
String quoteMoneyAr(num? n) {
  if (n == null) return '—';
  return '${quoteNumAr(n)} ج.م';
}

/// «٪٤٠»
String quotePercentAr(num? n) => n == null ? '—' : '٪${quoteNumAr(n)}';

/// 2026-12-16 -> «٢٦ / ١٢ / ١٦» (yy / mm / dd, as the approved sheet prints).
String quoteDateAr(DateTime? d) {
  if (d == null) return '—';
  final yy = (d.year % 100).toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  return toArabicDigits('$yy / $mm / $dd');
}

String quoteDateFromIsoAr(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  return quoteDateAr(DateTime.tryParse(iso));
}

/// «٢٦ / ٠٠١» — the offer number as the database issued it.
String quoteOfferNoAr(String raw) {
  if (raw.isEmpty) return '—';
  // Issued numbers look like «26/001»; the sheet prints «٢٦ / ٠٠١».
  final parts = raw.split('/');
  if (parts.length == 2) {
    return toArabicDigits('${parts[0].trim()} / ${parts[1].trim()}');
  }
  return toArabicDigits(raw);
}

// --- the data model ------------------------------------------------------

/// One بند: the name, the human basis line, the price. Nothing else is ever
/// shown to the customer — no unit price column, no cost, no margin.
class QuoteDocLine {
  const QuoteDocLine({
    required this.title,
    required this.basisLine,
    required this.amount,
  });

  final String title;
  final String basisLine;
  final double amount;

  factory QuoteDocLine.fromJson(Map<String, dynamic> j) => QuoteDocLine(
        title: (j['title'] as String? ?? '').trim(),
        basisLine: (j['basis_line'] as String? ?? '').trim(),
        amount: (j['line_total'] as num?)?.toDouble() ?? 0,
      );
}

/// One row of «الخامات المستخدمة»: الخامة · الكود · النوع.
class QuoteDocMaterial {
  const QuoteDocMaterial({
    required this.name,
    required this.code,
    required this.kind,
  });

  final String name;
  final String code;
  final String kind;

  factory QuoteDocMaterial.fromJson(Map<String, dynamic> j) =>
      QuoteDocMaterial(
        name: (j['name'] as String? ?? '').trim(),
        code: (j['code'] as String? ?? '').trim(),
        kind: (j['kind'] as String? ?? '').trim(),
      );
}

/// One line of the سجل: «٢٦ / ٠٠٢ (معتمد)».
class QuoteDocHistoryRow {
  const QuoteDocHistoryRow({
    required this.offerNumber,
    required this.status,
    required this.isCurrent,
  });

  final String offerNumber;
  final String status;
  final bool isCurrent;

  String get statusAr => switch (status) {
        'draft' => 'مسودة',
        'sent' => 'قيد المراجعة',
        'accepted' => 'معتمد',
        'rejected' => 'مرفوض',
        'expired' => 'منتهي',
        'superseded' => 'مستبدل',
        'cancelled' => 'ملغي',
        _ => '—',
      };
}

/// Everything the sheet prints, in the order it prints it.
class QuoteDocumentData {
  const QuoteDocumentData({
    required this.offerNumber,
    required this.roomName,
    required this.issuedAt,
    required this.validUntil,
    required this.expired,
    required this.clientName,
    required this.clientPhone,
    required this.clientAddress,
    required this.executionPeriod,
    required this.warranty,
    required this.payments,
    required this.pricingConfidence,
    required this.items,
    required this.materials,
    required this.total,
    required this.depositPercent,
    required this.depositEgp,
    required this.balanceEgp,
    required this.vatNote,
    required this.terms,
    required this.exclusions,
    required this.history,
    required this.versionStatus,
    required this.companyName,
    required this.companyAddress,
    required this.companyPhone1,
    required this.companyPhone2,
    required this.issuerName,
    this.payFirstPercent,
    this.payMakingPercent,
    this.payDeliveryPercent,
    this.payFirstEgp,
    this.payMakingEgp,
    this.payDeliveryEgp,
    this.pageNumber = 1,
    this.pageCount = 1,
  });

  final String offerNumber;
  final String roomName;
  final DateTime? issuedAt;
  final String? validUntil;
  final bool expired;
  final String clientName;
  final String clientPhone;
  final String clientAddress;

  // Employee-entered. Empty string = not written yet, and the sheet prints «—».
  final String executionPeriod;
  final String warranty;
  final String payments;

  /// 'confirmed' | 'estimate' | null. Null = no badge at all.
  final String? pricingConfidence;

  final List<QuoteDocLine> items;
  final List<QuoteDocMaterial> materials;
  final double total;
  final int? depositPercent;
  final double? depositEgp;
  final double? balanceEgp;
  final String vatNote;
  final List<String> terms;
  final String exclusions;
  final List<QuoteDocHistoryRow> history;

  /// quote_versions.status.
  final String versionStatus;

  final String companyName;
  final String companyAddress;
  final String companyPhone1;
  final String companyPhone2;
  final String issuerName;

  // الدفعات التلاتة. كلها null لو الموظف لسه ماكتبهمش.
  final int? payFirstPercent;
  final int? payMakingPercent;
  final int? payDeliveryPercent;
  final double? payFirstEgp;
  final double? payMakingEgp;
  final double? payDeliveryEgp;

  final int pageNumber;
  final int pageCount;

  /// العرض متقسم تلات دفعات؟
  bool get hasSplit =>
      payFirstPercent != null &&
      payMakingPercent != null &&
      payDeliveryPercent != null;

  bool get isApproved => versionStatus == 'accepted';
  bool get isCancelled =>
      versionStatus == 'cancelled' ||
      versionStatus == 'superseded' ||
      versionStatus == 'rejected';
  bool get isExpired => expired || versionStatus == 'expired';

  /// «تسعير مؤكد» / «تسعير تقديري» / '' when the employee did not choose.
  String get confidenceAr => switch (pricingConfidence) {
        'confirmed' => 'تسعير مؤكد',
        'estimate' => 'تسعير تقديري',
        _ => '',
      };

  /// Built straight from the two RPC payloads. No defaults are invented: an
  /// absent value becomes an empty string and the sheet prints «—».
  factory QuoteDocumentData.fromApi(
    Map<String, dynamic> quote,
    List<dynamic> history, {
    String issuerName = '',
    int pageNumber = 1,
    int pageCount = 1,
  }) {
    final company = (quote['company'] as Map?)?.cast<String, dynamic>() ?? {};
    final rawItems = (quote['items'] as List?) ?? const [];
    final rawMaterials = (quote['materials'] as List?) ?? const [];
    final rawTerms = (quote['terms'] as List?) ?? const [];
    return QuoteDocumentData(
      offerNumber: (quote['offer_number'] as String? ?? ''),
      roomName: (quote['room_name'] as String? ?? '').trim(),
      issuedAt: DateTime.tryParse(quote['issued_at']?.toString() ?? ''),
      validUntil: quote['valid_until']?.toString(),
      expired: quote['expired'] == true,
      clientName: (quote['client_name'] as String? ?? '').trim(),
      clientPhone: (quote['client_phone'] as String? ?? '').trim(),
      clientAddress: (quote['address'] as String? ?? '').trim(),
      executionPeriod: (quote['execution_period'] as String? ?? '').trim(),
      warranty: (quote['warranty_terms'] as String? ?? '').trim(),
      payments: (quote['terms_ar'] as String? ?? '').trim(),
      pricingConfidence: quote['pricing_confidence'] as String?,
      items: [
        for (final i in rawItems)
          QuoteDocLine.fromJson((i as Map).cast<String, dynamic>()),
      ],
      materials: [
        for (final m in rawMaterials)
          QuoteDocMaterial.fromJson((m as Map).cast<String, dynamic>()),
      ],
      total: (quote['total'] as num?)?.toDouble() ?? 0,
      depositPercent: (quote['deposit_percent'] as num?)?.toInt(),
      depositEgp: (quote['deposit_egp'] as num?)?.toDouble(),
      balanceEgp: (quote['balance_egp'] as num?)?.toDouble(),
      vatNote: (quote['vat_note'] as String? ?? '').trim(),
      terms: [for (final t in rawTerms) t.toString()],
      exclusions: (quote['exclusions'] as String? ?? '').trim(),
      history: [
        for (final h in history)
          QuoteDocHistoryRow(
            offerNumber: ((h as Map)['offer_number'] as String? ?? ''),
            status: (h['status'] as String? ?? ''),
            isCurrent: h['is_current'] == true,
          ),
      ],
      payFirstPercent: (quote['pay_first_percent'] as num?)?.toInt(),
      payMakingPercent: (quote['pay_making_percent'] as num?)?.toInt(),
      payDeliveryPercent: (quote['pay_delivery_percent'] as num?)?.toInt(),
      payFirstEgp: (quote['pay_first_egp'] as num?)?.toDouble(),
      payMakingEgp: (quote['pay_making_egp'] as num?)?.toDouble(),
      payDeliveryEgp: (quote['pay_delivery_egp'] as num?)?.toDouble(),
      versionStatus: (quote['version_status'] as String? ?? ''),
      companyName: (company['name'] as String? ?? '').trim(),
      companyAddress: (company['address'] as String? ?? '').trim(),
      companyPhone1: (company['phone1'] as String? ?? '').trim(),
      companyPhone2: (company['phone2'] as String? ?? '').trim(),
      issuerName: issuerName,
      pageNumber: pageNumber,
      pageCount: pageCount,
    );
  }
}

// ---------------------------------------------------------------------------
// The sheet itself. Stateless, no scrolling: this exact widget is what the
// screen shows AND what the PDF export rasterises.
// ---------------------------------------------------------------------------

class QuoteDocument extends StatelessWidget {
  const QuoteDocument({super.key, required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    return DefaultTextStyle(
      style: TextStyle(
        fontFamily: Q.plex,
        fontSize: context.sizes.f(10),
        color: Q.ink,
        decoration: TextDecoration.none,
      ),
      child: Container(
      color: Q.sheet,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(data: d),
          const SizedBox(height: 12),
          Container(height: 1, color: Q.primary),
          const SizedBox(height: 10),
          _SectionLabel(text: 'بيانات العرض'),
          const SizedBox(height: 8),
          _OfferData(data: d),
          const SizedBox(height: 12),
          _SectionLabel(text: 'البنود', badge: d.confidenceAr),
          const SizedBox(height: 6),
          _Items(items: d.items, total: d.total),
          if (d.materials.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Materials(materials: d.materials),
          ],
          const SizedBox(height: 10),
          _Totals(data: d),
          if (d.vatNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              d.vatNote,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(9.5),
                height: 1.6,
                color: Q.quiet,
              ),
            ),
          ],
          if (d.terms.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SectionLabel(text: 'الشروط والأحكام'),
            const SizedBox(height: 7),
            _Terms(terms: d.terms),
          ],
          if (d.exclusions.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Excluded(text: d.exclusions),
          ],
          if (d.history.length > 1) ...[
            const SizedBox(height: 8),
            _HistoryLine(data: d),
          ],
          const SizedBox(height: 14),
          _SignatureRow(data: d),
          const SizedBox(height: 12),
          Container(height: 1, color: Q.sheetBorder),
          const SizedBox(height: 10),
          _Footer(data: d),
        ],
      ),
      ),
    );
  }
}