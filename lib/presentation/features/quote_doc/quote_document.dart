import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import 'quote_palette.dart';
import '../../../core/theme/theme.dart';

export 'quote_palette.dart';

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

// --- letterhead ----------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Logo + company on the right, as the approved sheet prints it.
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              'assets/brand/omran-lockup-dark@2x.png',
              height: 30,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 4),
            Text(
              data.companyName.isEmpty ? '—' : data.companyName,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(10.5),
                fontWeight: FontWeight.w600,
                color: Q.ink,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'تصنيع وتوريد وتركيب الأثاث',
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(9.5),
                color: Q.label,
              ),
            ),
          ],
        ),
        const Spacer(),
        // Title on the left.
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'عرض سعر',
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(24),
                fontWeight: FontWeight.w700,
                height: 1.1,
                color: Q.ink,
              ),
            ),
            const SizedBox(height: 10),
            _MetaTable(data: data),
          ],
        ),
      ],
    );
  }
}

// --- رقم العرض / التاريخ / الصلاحية --------------------------------------

class _MetaTable extends StatelessWidget {
  const _MetaTable({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(context, 'رقم العرض', ltrIsolate(quoteOfferNoAr(data.offerNumber))),
        _row(context, 'التاريخ', ltrIsolate(quoteDateAr(data.issuedAt))),
        _row(context, 
          'الصلاحية',
          data.validUntil == null
              ? '—'
              : 'حتى ${ltrIsolate(quoteDateFromIsoAr(data.validUntil))}',
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 62,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(10),
                  color: Q.label,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(10.5),
                fontWeight: FontWeight.w600,
                color: Q.ink,
              ),
            ),
          ],
        ),
      );
}

// --- section label with its rule -----------------------------------------

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, this.badge});

  final String text;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: context.sizes.f(11),
            fontWeight: FontWeight.w600,
            height: 1.3,
            color: Q.ink,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: Q.rowLine)),
        if (badge != null && badge!.isNotEmpty) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              border: Border.all(color: Q.dash),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              badge!,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(9.5),
                color: Q.ink,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// --- بيانات العرض: الوحدة / الاسم / الموبايل / العنوان + 3 خانات -----------

class _OfferData extends StatelessWidget {
  const _OfferData({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Q.sheetBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _cell(context, 'الوحدة', data.roomName),
              _cell(context, 'الاسم', data.clientName),
              _cell(context, 'الموبايل', data.clientPhone, ltr: true),
              _cell(context, 'العنوان', data.clientAddress),
            ],
          ),
          Container(height: 1, color: Q.sheetBorder),
          Row(
            children: [
              _cell(context, 'مدة التنفيذ', data.executionPeriod, flex: 2),
              _cell(context, 'الضمان', data.warranty),
              _cell(context, 'الدفعات', data.payments, compact: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    String label,
    String value, {
    bool ltr = false,
    int flex = 1,
    bool compact = false,
  }) =>
      Expanded(
        flex: flex,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 7, vertical: 6),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Q.sheetBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(9),
                  color: Q.label,
                ),
              ),
              const SizedBox(height: 3),
              if (ltr)
                Q.ltr(
                  Text(
                    value.isEmpty ? '—' : toArabicDigits(value),
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: context.sizes.f(10.5),
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: Q.ink,
                    ),
                  ),
                )
              else
                Text(
                  value.isEmpty ? '—' : value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: compact ? 9.5 : 10.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: Q.ink,
                  ),
                ),
            ],
          ),
        ),
      );
}

// --- البنود: الاسم يمين، البيان في الوسط باهت، السعر شمال ---------------------

class _Items extends StatelessWidget {
  const _Items({required this.items, required this.total});

  final List<QuoteDocLine> items;
  final double total;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      // A quote with no lines prints one line for the total, never a blank box.
      return _row(context, title: 'عرض السعر', basis: '', amount: total, last: true);
    }
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          _row(context, 
            title: items[i].title,
            basis: items[i].basisLine,
            amount: items[i].amount,
            last: i == items.length - 1,
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context, {
    required String title,
    required String basis,
    required double amount,
    required bool last,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Q.rowLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              title,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(12),
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: Q.ink,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              basis,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(9.5),
                height: 1.4,
                color: Q.label,
              ),
            ),
          ),
          SizedBox(
            width: 78,
            child: Q.ltr(
              Text(
                quoteNumAr(amount),
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(13),
                  fontWeight: FontWeight.w400,
                  color: Q.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- الخامات المستخدمة: الخامة · الكود · النوع ----------------------------

class _Materials extends StatelessWidget {
  const _Materials({required this.materials});

  final List<QuoteDocMaterial> materials;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            'الخامات المستخدمة',
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: context.sizes.f(9.5),
              color: Q.label,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(height: 1, color: Q.sheetBorder),
        _row(context, null),
        for (final m in materials) _row(context, m),
        Container(height: 1, color: Q.sheetBorder),
      ],
    );
  }

  /// One row of the materials block. A null [m] builds the header row.
  /// The code column only exists while [kShowMaterialCodes] is true.
  Widget _row(BuildContext context, QuoteDocMaterial? m) {
    final header = m == null;
    final style = header ? _mHead(context) : _mBody(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: header
            ? null
            : const Border(bottom: BorderSide(color: Q.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                header ? 'الخامة' : (m.name.isEmpty ? '—' : m.name),
                style: style,
              ),
            ),
          ),
          if (kShowMaterialCodes)
            Expanded(
              flex: 4,
              child: Align(
                alignment: AlignmentDirectional.center,
                child: Text(
                  header ? 'الكود' : (m.code.isEmpty ? '—' : m.code),
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ),
            ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                header ? 'النوع' : (m.kind.isEmpty ? '—' : m.kind),
                textAlign: TextAlign.left,
                style: style,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _mHead(BuildContext context) => TextStyle(
  fontFamily: Q.plex,
  fontSize: context.sizes.f(9.5),
  fontWeight: FontWeight.w600,
  color: Q.label,
);

TextStyle _mBody(BuildContext context) => TextStyle(
  fontFamily: Q.plex,
  fontSize: context.sizes.f(10),
  color: Q.ink,
);

// --- إجمالي الوحدة + المقدم + الباقي ---------------------------------------

class _Totals extends StatelessWidget {
  const _Totals({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Column(
      children: [
        Container(height: 1.4, color: Q.primary),
        const SizedBox(height: 6),
        _line(context, 
          label: 'إجمالي الوحدة',
          value: quoteMoneyAr(d.total),
          loud: true,
        ),
        if (d.hasSplit) ...[
          _line(context, 
            label:
                'الدفعة الأولى عند الاعتماد (${quotePercentAr(d.payFirstPercent)})',
            value: quoteMoneyAr(d.payFirstEgp),
          ),
          _line(context, 
            label:
                'الدفعة الثانية وقت التصنيع (${quotePercentAr(d.payMakingPercent)})',
            value: quoteMoneyAr(d.payMakingEgp),
          ),
          _line(context, 
            label:
                'الدفعة الثالثة عند التسليم (${quotePercentAr(d.payDeliveryPercent)})',
            value: quoteMoneyAr(d.payDeliveryEgp),
            last: true,
          ),
        ] else ...[
          if (d.depositEgp != null)
            _line(context, 
              label: 'المقدم المطلوب (${quotePercentAr(d.depositPercent)})',
              value: quoteMoneyAr(d.depositEgp),
            ),
          if (d.balanceEgp != null)
            _line(context, 
              label: 'الباقي بعد المقدم',
              value: quoteMoneyAr(d.balanceEgp),
              last: true,
            ),
        ],
      ],
    );
  }

  Widget _line(
    BuildContext context, {
    required String label,
    required String value,
    bool loud = false,
    bool last = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Q.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: loud ? 12 : 10,
                fontWeight: loud ? FontWeight.w700 : FontWeight.w400,
                color: Q.ink,
              ),
            ),
          ),
          Q.ltr(
            Text(
              value,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: loud ? 17 : 11,
                fontWeight: loud ? FontWeight.w700 : FontWeight.w400,
                color: loud ? Q.primary : Q.money,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- الشروط الستة -------------------------------------------------------

class _Terms extends StatelessWidget {
  const _Terms({required this.terms});

  final List<String> terms;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < terms.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 2.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 12,
                  child: Text(
                    toArabicDigits('${i + 1}'),
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: context.sizes.f(9.5),
                      fontWeight: FontWeight.w600,
                      color: Q.orange,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    terms[i],
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: context.sizes.f(9.5),
                      height: 1.6,
                      color: Q.quiet,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Excluded extends StatelessWidget {
  const _Excluded({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'غير مشمول: ',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: context.sizes.f(9.5),
            fontWeight: FontWeight.w600,
            height: 1.6,
            color: Q.ink,
          ),
        ),
        Expanded(
          child: Text(
            text,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: context.sizes.f(9.5),
              height: 1.55,
              color: Q.quiet,
            ),
          ),
        ),
      ],
    );
  }
}

// --- سجل العروض -------------------------------------------------------

class _HistoryLine extends StatelessWidget {
  const _HistoryLine({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    // The sheet labels the same line differently once the quote is approved.
    final label = data.isApproved ? 'العروض السابقة: ' : 'سجل العروض: ';
    final parts = [
      for (final h in data.history)
        '${quoteOfferNoAr(h.offerNumber)} (${h.statusAr})',
    ];
    return Text(
      '$label${parts.join('  ·  ')}',
      textAlign: TextAlign.right,
      style: TextStyle(
        fontFamily: Q.plex,
        fontSize: context.sizes.f(9.5),
        height: 1.6,
        color: Q.label,
      ),
    );
  }
}

// --- التوقيع + الأختام --------------------------------------------------

class _SignatureRow extends StatelessWidget {
  const _SignatureRow({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The stamp sits above the signature row, centred on the gap between
        // the two cells, exactly as the sheet places it.
        Center(
          child: QuoteStamp(
            kind: data.isApproved
                ? QuoteStampKind.approved
                : QuoteStampKind.quotation,
            offerNumber: data.offerNumber,
            issuedAt: data.issuedAt,
            size: 108,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Right cell: عن عمران — التوقيع
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 22,
                    child: CustomPaint(painter: _SignatureSquiggle()),
                  ),
                  Container(height: 1, color: Q.label),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'عن عمران — التوقيع',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: Q.plex,
                            fontSize: context.sizes.f(9),
                            color: Q.label,
                          ),
                        ),
                      ),
                      Q.ltr(
                        Text(
                          quoteDateAr(data.issuedAt),
                          style: TextStyle(
                            fontFamily: Q.plex,
                            fontSize: context.sizes.f(9),
                            color: Q.label,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            // Left cell: توقيع العميل — الموافقة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 22),
                  Container(height: 1, color: Q.label),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'توقيع العميل — الموافقة',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: Q.plex,
                            fontSize: context.sizes.f(9),
                            color: Q.label,
                          ),
                        ),
                      ),
                      Text(
                        'التاريخ',
                        style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: context.sizes.f(9),
                          color: Q.label,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SignatureSquiggle extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Q.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.78)
      ..cubicTo(size.width * 0.22, size.height * 0.18,
          size.width * 0.34, size.height * 0.95,
          size.width * 0.48, size.height * 0.45)
      ..cubicTo(size.width * 0.60, size.height * 0.05,
          size.width * 0.72, size.height * 0.80,
          size.width * 0.92, size.height * 0.55);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// --- الختم ---------------------------------------------------------------

enum QuoteStampKind { quotation, approved }

/// The circular stamp. Drawn, not an image, so it prints crisply at any size
/// and carries the real offer number and date.
class QuoteStamp extends StatelessWidget {
  const QuoteStamp({
    super.key,
    required this.kind,
    required this.offerNumber,
    required this.issuedAt,
    this.size = 62,
  });

  final QuoteStampKind kind;
  final String offerNumber;
  final DateTime? issuedAt;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = kind == QuoteStampKind.approved ? Q.orange : Q.primary;
    final label = kind == QuoteStampKind.approved ? 'معتمد' : 'عرض سعر';
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StampPainter(
          color: color,
          label: label,
          date: quoteDateAr(issuedAt),
          number: quoteOfferNoAr(offerNumber),
        ),
      ),
    );
  }
}

class _StampPainter extends CustomPainter {
  _StampPainter({
    required this.color,
    required this.label,
    required this.date,
    required this.number,
  });

  final Color color;
  final String label;
  final String date;
  final String number;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final s = size.width;

    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, s * 0.016);
    canvas.drawCircle(c, r - 1, ring);
    canvas.drawCircle(c, r * 0.78,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, s * 0.011));

    // Text around the ring.
    _arcText(canvas, c, r * 0.885, 'عمران للأثاث والتصنيع',
        math.pi * 0.95, math.pi * 2.05, color, s * 0.072);
    // Centre stack: label, latin, date, number. Spaced so nothing overlaps.
    final tp = TextPainter(textDirection: TextDirection.rtl);

    void centre(String text, double fontSize, FontWeight weight, double dy,
        {String family = Q.plex}) {
      tp.text = TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
        ),
      );
      tp.layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy + dy));
    }

    centre(label, 15, FontWeight.w700, -s * 0.20);
    centre(ltrIsolate(date), 9, FontWeight.w400, s * 0.02);
    centre('رقم ${ltrIsolate(number)}', 9, FontWeight.w400, s * 0.13);
  }

  /// Lays characters along a circular arc, centred on [from]..[to].
  void _arcText(
    Canvas canvas,
    Offset centre,
    double radius,
    String text,
    double from,
    double to,
    Color color,
    double fontSize, {
    bool flip = false,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    final step = (to - from) / text.length;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch.trim().isEmpty) continue;
      tp.text = TextSpan(
        text: ch,
        style: TextStyle(
          fontFamily: Q.plex,
          fontSize: fontSize,
          color: color,
        ),
      );
      tp.layout();
      final a = from + step * (i + 0.5);
      canvas.save();
      canvas.translate(
        centre.dx + radius * math.cos(a),
        centre.dy + radius * math.sin(a),
      );
      canvas.rotate(flip ? a + math.pi / 2 : a - math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StampPainter old) =>
      old.color != color ||
      old.label != label ||
      old.date != date ||
      old.number != number;
}

// --- الفوتر --------------------------------------------------------------

class _Footer extends StatelessWidget {
  const _Footer({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final phones = [
      if (d.companyPhone1.isNotEmpty) toArabicDigits(d.companyPhone1),
      if (d.companyPhone2.isNotEmpty) toArabicDigits(d.companyPhone2),
    ].join(' / ');
    // Same separators as the approved sheet: «—» after the name, «·» before
    // the phone block.
    final line = [
      if (d.companyName.isNotEmpty) d.companyName,
      if (d.companyAddress.isNotEmpty) d.companyAddress,
    ].join(' — ') +
        (phones.isEmpty ? '' : ' · تليفون: $phones');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/brand/omran-lockup-dark@2x.png',
          height: 13,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 6),
        Expanded(
          // One line, always: the small print scales down to the width it has
          // instead of wrapping, exactly as the sheet prints it.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.center,
            child: Text(
              line,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(7.2),
                color: Q.label,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'صفحة ${toArabicDigits('${d.pageNumber}')} من ${toArabicDigits('${d.pageCount}')}',
          maxLines: 1,
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: context.sizes.f(7.2),
            color: Q.label,
          ),
        ),
      ],
    );
  }
}
