
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../new_request/section_content.dart';
import '../new_request/room_localization.dart';
import '../../../core/theme/theme.dart';
import '../../../core/workshop_info.dart';
import '../../../core/json_num.dart';


part 'quote_document_sections_a.dart';
part 'quote_document_sections_b.dart';

// THE quote document.
//
// This file is the single source of truth for the quote sheet: the customer
// screen renders it, and the PDF export rasterises this exact widget. There is
// no second layout anywhere — if the sheet changes, it changes here once.
//
// Nothing in this file computes money. Every number arrives from the database
// (get_quote / get_quote_history). The only arithmetic allowed is formatting.

// الكود اللاتيني للمادة (AL-07، GR-04 …) ظاهر في الورقة زي النسخة المعتمدة.
// لو اتقرر شيله: false بيشيل عمود «الكود» من الخامات المستخدمة ويسيب
// الخامة والنوع، ومش بيتغير أي حاجة تانية.
const bool kShowMaterialCodes = true;

/// عرض الورقة بتصميمها — الشاشة والـPDF بيترسموا بيه عشان يبقوا نفس البكسلات.
const double kQuoteDocDesignWidth = 358.0;

/// الهامش الأفقي جوه الورقة (يمين وشمال). أي جزء بيتصدّر لوحده — زي ترويسة
/// صفحة البنود التابعة — بياخد نفس الهامش عشان أعمدته تطلع فوق أعمدتها.
const double kQuoteDocPadH = 20;

// numbers, Arabic-Indic, formatted once

/// 62000 -> «٦٢٠٠٠». No currency, no thousands separator, no decimals unless asked.
String quoteNumAr(num? n, {int decimals = 0}) =>
    formatNumberAr(n, decimals: decimals);

/// 62000 -> «٦٢٠٠٠ ج.م». Same formatter the rest of the app uses.
String quoteMoneyAr(num? n) => formatEgp(n).isEmpty ? '—' : formatEgp(n);

/// «٪٤٠» — النسبة معزولة LTR زي أي رقم في التطبيق.
String quotePercentAr(num? n) =>
    n == null ? '—' : ltrIsolate('٪${toArabicDigits('${n.round()}')}');

/// خلية «الدفعات» في مستند العرض: النسب بس — «٪٤٠/٪٣٠/٪٣٠» في سطر واحد.
///
/// قبل كده كانت بتاخد نص الشروط الكامل (`quote_terms_ar`) وتتقص في خلية
/// بسطرين، فالعميل كان بيشوف أول جملة من الشروط مقطوعة في جدول البيانات.
/// النص الكامل مكانه شيت الاعتماد، والستة بنود في بلوك «الشروط والأحكام».
String quotePaymentSplitAr({
  int? first,
  int? making,
  int? delivery,
  int? deposit,
}) {
  final split = <int>[?first, ?making, ?delivery];
  // العزل لازم: «٪٤٠/٪٣٠/٪٣٠» في سطر عربي بيترسم بالعكس (٣٠/٣٠/٤٠) لأن
  // الشرطة المايلة محايدة في الـbidi. بالعزل الترتيب بيفضل زي ما اتكتب.
  if (split.length == 3 && split.every((p) => p > 0)) {
    // من غير عزل جوه عزل: النسب بتتبني هنا من الأرقام نفسها.
    return ltrIsolate(
      split.map((p) => '٪${toArabicDigits('$p')}').join('/'),
    );
  }
  if (deposit != null && deposit > 0) return ltrIsolate(quotePercentAr(deposit));
  return '';
}

/// 2026-12-16 -> «١٦ ديسمبر ٢٠٢٦» — نفس صيغة التاريخ في باقي التطبيق.
String quoteDateAr(DateTime? d) {
  if (d == null) return '—';
  return formatDateAr(d.toIso8601String());
}

String quoteDateFromIsoAr(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  return quoteDateAr(DateTime.tryParse(iso));
}

/// «٢٦ / ٠٠١» — the offer number as the database issued it.
/// رقم العرض زي ما الداتابيز أصدرته — لاتيني ومعزول.
///
/// الأرقام العربي-هندية للقيم اللي العميل بيقراها (فلوس، تواريخ، أعداد)،
/// لكن المعرّفات بتفضل لاتيني: العميل بيقولها للتشغيل والتيم، وخلط حروف
/// لاتيني مع أرقام عربي بيلخبط شكلها في السطر.
String quoteOfferNoAr(String raw) {
  if (raw.isEmpty) return '—';
  return ltrIsolate(raw.trim());
}

/// «٠٠١٠٣٣/٢٦» — الرقم اللي على الختم بس: التسلسل كامل، شرطة مائلة، والسنة
/// بحرفين. الهيدر والميتاداتا بيفضلوا بالرقم الكامل (OM-001033-Q1).
/// الختم ١٠٨px على الورق، فالرقم الطويل مش بيتقرأ فيه.
String quoteSealNoAr(String offerNumber, DateTime? issuedAt) {
  final raw = offerNumber.trim();
  if (raw.isEmpty) return '—';

  final runs = RegExp(r'\d+').allMatches(raw).map((m) => m.group(0)!).toList();
  if (runs.isEmpty) return '—';

  String serial;
  String year;
  if (raw.contains('/')) {
    // صيغة الداتابيز نفسها: YY/NNN (مثال 26/001). بنعكسها لـNNN/YY.
    final parts = raw.split('/');
    final yy = RegExp(r'\d+').firstMatch(parts.first)?.group(0);
    final nn = RegExp(r'\d+').firstMatch(parts.last)?.group(0);
    if (yy == null || nn == null) return '—';
    year = yy.padLeft(2, '0');
    serial = nn;
  } else {
    // صيغة رقم الطلب: OM-001033-Q1 — التسلسل هو أطول مجموعة أرقام.
    serial = runs.reduce((a, b) => a.length >= b.length ? a : b);
    year = issuedAt == null
        ? '—'
        : (issuedAt.year % 100).toString().padLeft(2, '0');
  }
  return arDigits('$serial/$year');
}

// the data model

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
        amount: asDouble(j['line_total'], 0),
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

  /// نفس الحالة بلغة العميل.
  String statusLabel(AppLocalizations l10n) => switch (status) {
        'draft' => l10n.docStatusDraft,
        'sent' => l10n.docStatusSent,
        'accepted' => l10n.docStatusAccepted,
        'rejected' => l10n.docStatusRejected,
        'expired' => l10n.docStatusExpired,
        'superseded' => l10n.docStatusSuperseded,
        'cancelled' => l10n.docStatusCancelled,
        _ => '—',
      };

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
    this.termsEn = const <String>[],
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

  /// نفس البنود بالإنجليزي. فاضية = الورشة لسه مكاتبتهاش، والقايمة بترجع
  /// للعربي زي ما هو.
  final List<String> termsEn;

  /// اسم الشركة على الورقة بلغة القارئ: الإنجليزي لو المخزّن في القاعدة
  /// عربي أو فاضي، والعربي زي ما هو.
  String companyNameFor(AppLocalizations l10n) {
    final isArabic = AppFormats.of(l10n.localeName).isArabic;
    final v = companyName.trim();
    if (v.isNotEmpty && (isArabic || !hasArabicLetters(v))) return v;
    return isArabic ? WorkshopInfo.name : WorkshopInfo.nameEn;
  }

  /// عنوان الشركة على الورقة بلغة القارئ — نفس قاعدة الاسم.
  String companyAddressFor(AppLocalizations l10n) {
    final isArabic = AppFormats.of(l10n.localeName).isArabic;
    final v = companyAddress.trim();
    if (v.isNotEmpty && (isArabic || !hasArabicLetters(v))) return v;
    return isArabic ? WorkshopInfo.address : WorkshopInfo.addressEn;
  }

  /// البنود بلغة العميل: الإنجليزي لو موجود، وإلا العربي.
  List<String> termsFor(AppLocalizations l10n) {
    final isArabic = AppFormats.of(l10n.localeName).isArabic;
    return (!isArabic && termsEn.isNotEmpty) ? termsEn : terms;
  }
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
  /// «Confirmed pricing» / «Estimated pricing» في الإنجليزي.
  String confidenceLabel(AppLocalizations l10n) => switch (pricingConfidence) {
        'confirmed' => l10n.docPricingConfirmed,
        'estimate' => l10n.docPricingEstimate,
        _ => '',
      };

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
    final items = <QuoteDocLine>[
      for (final i in rawItems)
        QuoteDocLine.fromJson((i as Map).cast<String, dynamic>()),
    ];
    // الإجمالي لازم يظهر دايمًا: لو الـRPC مارجّعوش، بنجمعه من بنود العرض.
    final total = asDoubleOrNull(quote['total']) ??
        items.fold<double>(0, (sum, line) => sum + line.amount);
    final rawMaterials = (quote['materials'] as List?) ?? const [];
    final rawTerms = (quote['terms'] as List?) ?? const [];
    // الشروط بالإنجليزي بتيجي في نفس الشكل؛ فاضية = الورشة لسه مكاتبتهاش.
    final rawTermsEn = (quote['terms_en'] as List?) ?? const [];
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
      payments: quotePaymentSplitAr(
        first: asIntOrNull(quote['pay_first_percent']),
        making: asIntOrNull(quote['pay_making_percent']),
        delivery: asIntOrNull(quote['pay_delivery_percent']),
        deposit: asIntOrNull(quote['deposit_percent']),
      ),
      pricingConfidence: quote['pricing_confidence'] as String?,
      items: items,
      materials: [
        for (final m in rawMaterials)
          QuoteDocMaterial.fromJson((m as Map).cast<String, dynamic>()),
      ],
      total: total,
      depositPercent: asIntOrNull(quote['deposit_percent']),
      depositEgp: asDoubleOrNull(quote['deposit_egp']),
      balanceEgp: asDoubleOrNull(quote['balance_egp']),
      vatNote: (quote['vat_note'] as String? ?? '').trim(),
      terms: [for (final t in rawTerms) t.toString()],
      termsEn: [for (final t in rawTermsEn) t.toString()],
      exclusions: (quote['exclusions'] as String? ?? '').trim(),
      history: [
        for (final h in history)
          QuoteDocHistoryRow(
            offerNumber: ((h as Map)['offer_number'] as String? ?? ''),
            status: (h['status'] as String? ?? ''),
            isCurrent: h['is_current'] == true,
          ),
      ],
      payFirstPercent: asIntOrNull(quote['pay_first_percent']),
      payMakingPercent: asIntOrNull(quote['pay_making_percent']),
      payDeliveryPercent: asIntOrNull(quote['pay_delivery_percent']),
      payFirstEgp: asDoubleOrNull(quote['pay_first_egp']),
      payMakingEgp: asDoubleOrNull(quote['pay_making_egp']),
      payDeliveryEgp: asDoubleOrNull(quote['pay_delivery_egp']),
      versionStatus: (quote['version_status'] as String? ?? ''),
      // اسم الشركة من إعدادات القاعدة، والنص الثابت لو الإعداد فاضي.
      companyName: (company['name'] as String? ?? '').trim().isEmpty
          ? WorkshopInfo.name
          : (company['name'] as String).trim(),
      companyAddress: (company['address'] as String? ?? '').trim(),
      companyPhone1: (company['phone1'] as String? ?? '').trim(),
      companyPhone2: (company['phone2'] as String? ?? '').trim(),
      issuerName: issuerName,
      pageNumber: pageNumber,
      pageCount: pageCount,
    );
  }
}

// The sheet itself. Stateless, no scrolling: this exact widget is what the
// screen shows AND what the PDF export rasterises.

class QuoteDocument extends StatelessWidget {
  const QuoteDocument({
    super.key,
    required this.data,
    this.totalsKey,
    this.materialsKey,
    this.headKey,
    this.dataKey,
    this.itemsKey,
    this.termsKey,
    this.signKey,
    this.footKey,
    this.pageNumber,
    this.pageCount,
    this.itemsScale = 1,
  });

  final QuoteDocumentData data;

  /// مفتاح اختياري على بلوك «إجمالي الوحدة + الدفعات»، بيستخدمه تصدير الـPDF
  /// عشان البلوك ما يتقطعش بين صفحتين.
  final Key? totalsKey;

  /// نفس الفكرة لجدول الخامات: ما يتقطعش بين صفحتين.
  final Key? materialsKey;

  /// مفاتيح بلوكات الورقة — تصدير الـPDF بيقيس بيها حدود كل بلوك عشان
  /// الصفحات تتقطع بين البلوكات مش في نصها.
  final Key? headKey;
  final Key? dataKey;
  final Key? itemsKey;
  final Key? termsKey;
  final Key? signKey;
  final Key? footKey;

  /// رقم الصفحة وعددها في الـPDF، بيتحددوا بعد ما نعرف الوثيقة هتتقسم كام.
  final int? pageNumber;
  final int? pageCount;

  /// تصغير صفوف البنود لوحدها لما الجدول مايلاقيش مكان في صفحة واحدة.
  /// ١ = المقاس العادي. باقي الورقة ما بيتغيرش.
  final double itemsScale;

  @override
  Widget build(BuildContext context) {
    final d = data;
    return DefaultTextStyle(
      style: TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(9),
        color: AppColors.heading,
        decoration: TextDecoration.none,
      ),
      child: Container(
      color: AppColors.surface,
      padding: const EdgeInsetsDirectional.fromSTEB(kQuoteDocPadH, 22, kQuoteDocPadH, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KeyedSubtree(
            key: headKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(data: d),
                // خط فاصل بعرض الورقة، ومسافة متساوية فوقه وتحته.
                const SizedBox(height: AppSpace.s8),
                Container(height: 0.94, color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          KeyedSubtree(key: dataKey, child: _OfferData(data: d)),
          const SizedBox(height: 9.02),
          KeyedSubtree(
            key: itemsKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionLabel(text: AppLocalizations.of(context).docItemsSection),
                const SizedBox(height: 4.51),
                _Items(
                  items: d.items,
                  total: d.total,
                  scale: itemsScale,
                ),
              ],
            ),
          ),
          if (d.materials.isNotEmpty) ...[
            const SizedBox(height: 7.52),
            KeyedSubtree(
              key: materialsKey,
              child: _Materials(materials: d.materials),
            ),
          ],
          const SizedBox(height: 7.52),
          KeyedSubtree(key: totalsKey, child: _Totals(data: d)),
          if (d.vatNote.isNotEmpty) ...[
            const SizedBox(height: 6.02),
            Text(
              d.vatNote,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(9),
                height: 1.504,
                color: AppColors.quieterText,
              ),
            ),
          ],
          if (d.termsFor(AppLocalizations.of(context)).isNotEmpty) ...[
            const SizedBox(height: 9.02),
            KeyedSubtree(
              key: termsKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionLabel(text: AppLocalizations.of(context).termsAndConditions),
                  const SizedBox(height: 5.26),
                  _Terms(terms: d.termsFor(AppLocalizations.of(context))),
                  if (d.exclusions.isNotEmpty) ...[
                    const SizedBox(height: 7.52),
                    _Excluded(text: d.exclusions),
                  ],
                ],
              ),
            ),
          ],
          if (d.history.length > 1) ...[
            const SizedBox(height: 6.02),
            _HistoryLine(data: d),
          ],
          const SizedBox(height: 10.53),
          KeyedSubtree(key: signKey, child: _SignatureRow(data: d)),
          KeyedSubtree(
            key: footKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 9.02),
                Container(height: 0.94, color: AppColors.sheetBorder),
                const SizedBox(height: 7.52),
                _Footer(data: d, pageNumber: pageNumber, pageCount: pageCount),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ── النسخ اللي بتقرا لغة العميل ────────────────────────────────────────────
// نفس القيم بس من AppFormats: الأرقام والتواريخ والمبالغ بلغة الواجهة.
// العربي بيرجع لنفس الدوال اللي فوق، فمفيش تنسيق بيتكتب مرتين.

/// رقم بلغة العميل: لاتيني في الإنجليزي.
String quoteNum(AppFormats f, num? n, {int decimals = 0}) =>
    f.number(n, decimals: decimals);

/// مبلغ بلغة العميل: «EGP 62,000» في الإنجليزي و«٦٢٠٠٠ ج.م» في العربي.
String quoteMoney(AppFormats f, num? n) => f.egp(n).isEmpty ? '—' : f.egp(n);

/// نسبة بلغة العميل: «40%» في الإنجليزي و«٪٤٠» في العربي.
String quotePercent(AppFormats f, num? n) => n == null
    ? '—'
    : (f.isArabic
        ? ltrIsolate('٪${toArabicDigits('${n.round()}')}')
        : '${f.digits(n.round())}%');

/// تاريخ بلغة العميل من نص ISO.
String quoteDateFromIso(AppFormats f, String? iso) =>
    (iso == null || iso.isEmpty) ? '—' : f.date(iso);

/// نفس رقم الختم بس بلغة العميل: لاتيني في الإنجليزي.
String quoteSealNo(AppFormats f, String offerNumber, DateTime? issuedAt) {
  final raw = offerNumber.trim();
  if (raw.isEmpty) return '—';

  final runs = RegExp(r'\d+').allMatches(raw).map((m) => m.group(0)!).toList();
  if (runs.isEmpty) return '—';

  String serial;
  String year;
  if (raw.contains('/')) {
    final parts = raw.split('/');
    final yy = RegExp(r'\d+').firstMatch(parts.first)?.group(0);
    final nn = RegExp(r'\d+').firstMatch(parts.last)?.group(0);
    if (yy == null || nn == null) return '—';
    year = yy.padLeft(2, '0');
    serial = nn;
  } else {
    serial = runs.reduce((a, b) => a.length >= b.length ? a : b);
    year = issuedAt == null
        ? '—'
        : (issuedAt.year % 100).toString().padLeft(2, '0');
  }
  return f.digits('$serial/$year');
}
