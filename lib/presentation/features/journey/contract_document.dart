import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/json_num.dart';
import '../../../core/payment_names.dart';
import '../../../core/theme/theme.dart';
import '../../../core/workshop_info.dart';
import '../../../l10n/app_localizations.dart';

// THE contract document.
//
// Same sheet as the quote document (quote_document.dart): same paper, same
// letterhead, same hairlines, same type scale. The customer reads the contract
// as a printed page, not as a list of cards.
//
// Nothing here computes money. Every number comes from get_order_contract.

/// عرض الورقة بتصميمها — الشاشة بتصغّرها على عرض الموبايل.
const double kContractDocDesignWidth = 358.0;

String _money(AppFormats f, num? n) => f.egp(n).isEmpty ? '—' : f.egp(n);
String _num(AppFormats f, num? n) => f.number(n);

/// الكمية: الصحيحة تطلع «٦» مش «٦٫٠»، واللي فيها كسر بيطلع بكسر واحد.
String _qty(AppFormats f, num? n) => n == null
    ? '—'
    : (n == n.roundToDouble() ? f.number(n) : f.number(n, decimals: 1));
/// التاريخ بنفس دالة التطبيق بالحرف — نفس ورقة العرض.
///
/// `formatDateAr` بتطلع «٢٣ ديسمبر ٢٠٢٦» وفي سطر عربي اليوم بيقعد جنب
/// الليبل (على اليمين) والسنة على الشمال، وده اللي ورقة العرض بتعمله.
/// أي عزل أو RLM زيادة بيقلب الترتيب ويخلي السنة جنب الليبل — فمفيش.
String _date(AppFormats f, String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final out = f.date(iso);
  return out.isEmpty ? '—' : out;
}

/// بند من بنود العقد: الاسم، الكمية، القيمة.
class ContractDocLine {
  const ContractDocLine({
    required this.title,
    required this.qty,
    required this.amount,
  });

  final String title;
  final double? qty;
  final double? amount;
}

/// دفعة من خطة السداد: الاسم، النسبة، المبلغ، الحالة.
class ContractDocInstalment {
  const ContractDocInstalment({
    required this.title,
    required this.percent,
    required this.amount,
    required this.state,
    required this.paid,
  });

  final String title;
  final int? percent;
  final double? amount;

  /// 'paid' / 'under_review' / 'rejected' / 'unknown' / 'due' / 'later'.
  final String state;
  final bool paid;
}

/// كل اللي الورقة بتطبعه، بترتيب طبعه.
class ContractDocumentData {
  const ContractDocumentData({
    required this.number,
    required this.orderNumber,
    required this.issuedAt,
    required this.signedAt,
    required this.signatureName,
    required this.customerName,
    required this.customerPhone,
    required this.productLine,
    required this.leadDays,
    required this.deliveryDate,
    required this.warranty,
    required this.replacementDays,
    required this.lines,
    required this.clauses,
    required this.total,
    required this.deposit,
    required this.balance,
    required this.instalments,
    required this.companyName,
    required this.companyAddress,
    required this.companyPhone1,
    required this.companyPhone2,
  });

  final String number;
  final String orderNumber;
  final DateTime? issuedAt;
  final DateTime? signedAt;
  final String signatureName;
  final String customerName;
  final String customerPhone;
  final String productLine;
  final int? leadDays;
  final String? deliveryDate;
  final String warranty;
  final int? replacementDays;
  final List<ContractDocLine> lines;

  /// بنود العقد كنصوص مرقّمة، مقسومة على أسطر المصدر.
  final List<String> clauses;

  final double total;
  final double? deposit;
  final double? balance;
  final List<ContractDocInstalment> instalments;

  final String companyName;
  final String companyAddress;
  final String companyPhone1;
  final String companyPhone2;

  bool get signed => signedAt != null;

  /// من غير اختراع: اللي مش في البيانات بيطلع «—».
  factory ContractDocumentData.fromApi(
    Map<String, dynamic> wrapper, {
    required AppLocalizations l10n,
    String companyName = '',
  }) {
    final formats = AppFormats.of(l10n.localeName);
    final c = (wrapper['contract'] as Map?)?.cast<String, dynamic>() ?? {};

    final lines = <ContractDocLine>[
      for (final it in ((c['lines'] as List?) ?? const [])
          .whereType<Map<dynamic, dynamic>>())
        ContractDocLine(
          title: (it['title'] as String? ?? '').trim(),
          qty: asDoubleOrNull(it['qty']),
          amount: asDoubleOrNull(it['amount']),
        ),
    ].where((l) => l.title.isNotEmpty).toList();

    final rawPayments = ((c['payments'] as List?) ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .toList();
    final instalments = <ContractDocInstalment>[
      for (final p in rawPayments)
        if ((asDoubleOrNull(p['amount_egp']) ?? 0) > 0)
          ContractDocInstalment(
            title: paymentKindTitleFor(
              p['kind'] as String? ?? '',
              isArabic: formats.isArabic,
            ),
            percent: asIntOrNull(p['percent']),
            amount: asDoubleOrNull(p['amount_egp']),
            state: _paymentState(l10n, p),
            paid: _paymentStateKey(p) == 'paid',
          ),
    ];

    final warrantyMonths = asIntOrNull(c['warranty_months']);
    final warrantyText = (c['warranty_text'] as String? ?? '').trim();

    return ContractDocumentData(
      number: (c['number'] as String? ?? '').trim(),
      orderNumber: (wrapper['order_number'] as String? ?? '').trim(),
      issuedAt: DateTime.tryParse(c['issued_at']?.toString() ?? ''),
      signedAt: DateTime.tryParse(c['signed_at']?.toString() ?? ''),
      signatureName: (c['signature_name'] as String? ?? '').trim(),
      customerName: (wrapper['customer_name'] as String? ?? '').trim(),
      customerPhone: (wrapper['customer_phone'] as String? ?? '').trim(),
      productLine: (c['product_line'] as String? ?? '').trim(),
      leadDays: asIntOrNull(c['lead_days']),
      deliveryDate: c['delivery_date'] as String?,
      warranty: warrantyText.isNotEmpty
          ? warrantyText
          : (warrantyMonths != null && warrantyMonths > 0
              ? l10n.docWarrantyMonths(formats.digits(warrantyMonths))
              : ''),
      replacementDays: asIntOrNull(c['replacement_days']),
      lines: lines,
      // الشروط بلغة القارئ: الإنجليزي لو الورشة كتبته، وإلا العربي زي ما هو.
      clauses: _clauses(
        formats.isArabic
            ? (c['terms'] as String? ?? '').trim()
            : ((c['terms_en'] as String? ?? '').trim().isNotEmpty
                ? (c['terms_en'] as String).trim()
                : (c['terms'] as String? ?? '').trim()),
      ),
      total: asDoubleOrNull(c['total_egp']) ?? 0,
      deposit: asDoubleOrNull(c['deposit_egp']),
      balance: asDoubleOrNull(c['balance_egp']),
      instalments: instalments,
      // الاسم والعنوان على الورقة بلغة القارئ، زي البنود بالظبط.
      companyName: _companyNameFor(companyName, isArabic: formats.isArabic),
      companyAddress:
          formats.isArabic ? WorkshopInfo.address : WorkshopInfo.addressEn,
      companyPhone1: WorkshopInfo.phone1,
      companyPhone2: WorkshopInfo.phone2,
    );
  }
}

/// حالة الدفعة على الورقة — نفس كلام شاشة الدفعات.
String _paymentState(AppLocalizations l10n, Map<dynamic, dynamic> p) {
  switch (p['state'] as String?) {
    case 'paid':
      return l10n.statePaid;
    case 'under_review':
      return l10n.docStateUnderReview;
    case 'rejected':
      return l10n.stateRejected;
    case 'unknown':
      return l10n.docStateCheckPayments;
    default:
      return p['due_now'] == true ? l10n.stateDue : l10n.docStateLater;
  }
}

String _paymentStateKey(Map<dynamic, dynamic> p) {
  switch (p['state'] as String?) {
    case 'paid':
      return 'paid';
    case 'under_review':
      return 'under_review';
    case 'rejected':
      return 'rejected';
    case 'unknown':
      return 'unknown';
    default:
      return p['due_now'] == true ? 'due' : 'later';
  }
}

/// نص البنود في القاعدة سطر لكل بند. لو جاء كتلة واحدة، بيفضل بند واحد
/// طويل — والورقة بتلفّه، مش بتقصّه.
/// اسم الشركة على العقد بلغة القارئ: الإنجليزي لو الاسم المخزّن عربي أو
/// فاضي، والعربي زي ما هو.
String _companyNameFor(String fromConfig, {required bool isArabic}) {
  final v = fromConfig.trim();
  if (v.isNotEmpty && (isArabic || !hasArabicLetters(v))) return v;
  return isArabic ? WorkshopInfo.name : WorkshopInfo.nameEn;
}

List<String> _clauses(String terms) {
  if (terms.isEmpty) return const [];
  final out = <String>[];
  for (final raw in terms.split('\n')) {
    var t = raw.trim();
    if (t.isEmpty) continue;
    // النص في القاعدة مرقّم أصلاً («١. نطاق العرض…»). بنشيل الرقم عشان
    // الورقة ترقّم مرة واحدة، مش مرتين.
    t = t.replaceFirst(RegExp(r'^[٠-٩0-9]+\s*[.)\-–]\s*'), '');
    if (t.isEmpty) continue;
    out.add(t);
  }
  return out;
}

// الورقة نفسها

class ContractDocument extends StatelessWidget {
  const ContractDocument({super.key, required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final l10n = AppLocalizations.of(context);
    return DefaultTextStyle(
      style: TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(9),
        color: AppColors.heading,
        decoration: TextDecoration.none,
      ),
      child: Container(
        color: AppColors.surface,
        padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Head(data: d),
            const SizedBox(height: AppSpace.s8),
            Container(height: 0.94, color: AppColors.primary),
            const SizedBox(height: 9.02),
            _SectionLabel(text: l10n.docPartiesSection),
            const SizedBox(height: 5.26),
            _Parties(data: d),
            const SizedBox(height: 9.02),
            _SectionLabel(text: l10n.docSubjectSection),
            const SizedBox(height: 5.26),
            _Facts(data: d),
            if (d.lines.isNotEmpty) ...[
              const SizedBox(height: 9.02),
              _SectionLabel(text: l10n.docScopeSection),
              const SizedBox(height: 4.51),
              _Items(lines: d.lines),
            ],
            if (d.clauses.isNotEmpty) ...[
              const SizedBox(height: 9.02),
              _SectionLabel(text: l10n.docTermsSection),
              const SizedBox(height: 5.26),
              _Clauses(clauses: d.clauses),
            ],
            const SizedBox(height: 9.02),
            _SectionLabel(text: l10n.docMoneySection),
            const SizedBox(height: 4.51),
            _Money(data: d),
            const SizedBox(height: 10.53),
            _Signatures(data: d),
            const SizedBox(height: 9.02),
            Container(height: 0.94, color: AppColors.sheetBorder),
            const SizedBox(height: 7.52),
            _Foot(data: d),
          ],
        ),
      ),
    );
  }
}

// الترويسة

class _Head extends StatelessWidget {
  const _Head({required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/brand/omran-lockup-dark.png',
                  height: 30,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  data.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(8.5),
                    color: AppColors.quietText,
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _metaLine(context, l10n.docContractNumber,
                      data.number.isEmpty ? '—' : ltrIsolate(data.number)),
                  const SizedBox(height: AppSpace.s4),
                  _metaLine(
                      context,
                      l10n.dateLabel,
                      _date(formats, data.issuedAt?.toIso8601String())),
                  if (data.orderNumber.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s4),
                    _metaLine(
                        context, l10n.orderNumber, ltrIsolate(data.orderNumber)),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s12),
        Row(
          children: [
            const Expanded(child: _TitleRule()),
            const SizedBox(width: AppSpace.s12),
            Text(
              l10n.docExecutionContract,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(19),
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            const Expanded(child: _TitleRule()),
          ],
        ),
      ],
    );
  }

  TextStyle _meta(BuildContext context) => TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(9),
        color: AppColors.quietText,
      );

  /// سطر ميتاداتا: الليبل على اليمين والقيمة على شماله — زي أي ترويسة عربية.
  /// الاتنين عنصرين منفصلين عشان الترتيب مايعتمدش على اتجاه النص.
  Widget _metaLine(BuildContext context, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: Directionality.of(context),
      children: [
        Text(label, maxLines: 1, style: _meta(context)),
        const SizedBox(width: AppSpace.s4),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _meta(context),
          ),
        ),
      ],
    );
  }
}

class _TitleRule extends StatelessWidget {
  const _TitleRule();

  @override
  Widget build(BuildContext context) =>
      Container(height: 0.94, color: AppColors.rowLine);
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(10.5),
            fontWeight: FontWeight.w600,
            height: 1.222,
            color: AppColors.heading,
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        Expanded(child: Container(height: 0.94, color: AppColors.rowLine)),
      ],
    );
  }
}

// طرفا العقد

class _Parties extends StatelessWidget {
  const _Parties({required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _head(context, l10n.docPartyFirst)),
            const SizedBox(width: AppSpace.s24),
            Expanded(child: _head(context, l10n.docPartySecond)),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Container(height: 0.94, color: AppColors.rowLine),
        const SizedBox(height: AppSpace.s2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(context, l10n.docName, data.companyName),
                  _line(context, l10n.docAddress, data.companyAddress),
                  _line(
                    context,
                    l10n.docWorkshopPhone,
                    '${formats.digits(data.companyPhone1)}\n'
                    '${formats.digits(data.companyPhone2)}',
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(context, l10n.docName, data.customerName),
                  _line(
                    context,
                    l10n.docClientPhone,
                    data.customerPhone.isEmpty
                        ? ''
                        : formats.digits(data.customerPhone),
                    ltr: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _head(BuildContext context, String t) => Text(
        t,
        style: TextStyle(
          fontFamily: AppText.sans,
          fontSize: context.sizes.f(13),
          fontWeight: FontWeight.w700,
          color: AppColors.heading,
        ),
      );

  Widget _line(
    BuildContext context,
    String label,
    String value, {
    bool ltr = false,
  }) {
    final v = value.trim();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
      decoration: const BoxDecoration(
        border: Border(
            bottom: BorderSide(color: AppColors.sheetBorder, width: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 70),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(10.5),
                color: AppColors.quietText,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: v.isEmpty
                ? Text(
                    '—',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9),
                      color: AppColors.quietText,
                    ),
                  )
                : Text(
                    ltr ? ltrIsolate(v) : v,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(10.5),
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: AppColors.heading,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// بيانات التنفيذ

class _Facts extends StatelessWidget {
  const _Facts({required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    return Column(
      children: [
        _row(context, l10n.docScopeRow, data.productLine),
        _row(
          context,
          l10n.docExecutionPeriod,
          (data.leadDays ?? 0) > 0
              ? l10n.docDaysValue(_num(formats, data.leadDays))
              : '',
        ),
        _row(context, l10n.docExpectedDeliveryDate,
            _date(formats, data.deliveryDate)),
        _row(context, l10n.docWarranty, data.warranty),
        _row(
          context,
          l10n.docReplacement,
          (data.replacementDays ?? 0) > 0
              ? l10n.docDaysValue(_num(formats, data.replacementDays))
              : '',
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final v = value.trim();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
      decoration: const BoxDecoration(
        border: Border(
            bottom: BorderSide(color: AppColors.sheetBorder, width: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(10.5),
                color: AppColors.quietText,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text(
              v.isEmpty ? '—' : v,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(10.5),
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: AppColors.heading,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// نطاق الأعمال

class _Items extends StatelessWidget {
  const _Items({required this.lines});

  final List<ContractDocLine> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(AppLocalizations.of(context).docItemColumn,
                  style: _head(context)),
            ),
            Expanded(
              flex: 2,
              child: Text(AppLocalizations.of(context).quantityLabel,
                  textAlign: TextAlign.center, style: _head(context)),
            ),
            Expanded(
              flex: 3,
              child: Text(AppLocalizations.of(context).docValueColumn,
                  textAlign: TextAlign.end, style: _head(context)),
            ),
          ],
        ),
        const SizedBox(height: 3.01),
        Container(height: 0.94, color: AppColors.sheetBorder),
        for (var i = 0; i < lines.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
            decoration: BoxDecoration(
              border: i == lines.length - 1
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppColors.rowLine)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    lines[i].title,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9),
                      height: 1.269,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      (lines[i].qty ?? 0) > 0
                          ? _qty(AppFormats.of(
                              AppLocalizations.of(context).localeName), lines[i].qty)
                          : '—',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(9),
                        color: AppColors.quietText,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      (lines[i].amount ?? 0) > 0
                          ? _num(AppFormats.of(
                              AppLocalizations.of(context).localeName),
                              lines[i].amount)
                          : '—',
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(9),
                        fontWeight: FontWeight.w600,
                        color: AppColors.heading,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Container(height: 0.94, color: AppColors.sheetBorder),
      ],
    );
  }

  TextStyle _head(BuildContext context) => TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(9),
        fontWeight: FontWeight.w600,
        color: AppColors.quietText,
      );
}

// البنود والشروط

class _Clauses extends StatelessWidget {
  const _Clauses({required this.clauses});

  final List<String> clauses;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < clauses.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 3.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 16,
                  child: Text(
                    AppFormats.of(AppLocalizations.of(context).localeName)
                        .digits(i + 1),
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9),
                      fontWeight: FontWeight.w700,
                      height: 1.504,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    // بند طويل بيلفّ على كام سطر، مفيش قص ولا نقاط.
                    clauses[i],
                    textAlign: TextAlign.start,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9),
                      height: 1.504,
                      color: AppColors.quieterText,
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

// المبالغ والسداد

class _Money extends StatelessWidget {
  const _Money({required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    return Column(
      children: [
        Container(height: 1.316, color: AppColors.primary),
        const SizedBox(height: 4.51),
        _line(
          context,
          label: l10n.docContractTotal,
          value: _money(formats, data.total),
          loud: true,
        ),
        if (data.instalments.isNotEmpty)
          for (var i = 0; i < data.instalments.length; i++)
            _instalment(context, data.instalments[i],
                last: i == data.instalments.length - 1)
        else ...[
          if (data.deposit != null)
            _line(context, label: l10n.docDeposit,
                value: _money(formats, data.deposit)),
          if (data.balance != null)
            _line(
              context,
              label: l10n.docRemaining,
              value: _money(formats, data.balance),
              last: true,
            ),
        ],
      ],
    );
  }

  Widget _instalment(BuildContext context, ContractDocInstalment p,
      {required bool last}) {
    final formats = AppFormats.of(AppLocalizations.of(context).localeName);
    final percent =
        p.percent != null ? ' (${formats.percent(p.percent)})' : '';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              '${p.title}$percent',
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(10),
                color: AppColors.heading,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _money(AppFormats.of(AppLocalizations.of(context).localeName),
                    p.amount),
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11),
                  color: AppColors.body,
                ),
              ),
              if (p.state.isNotEmpty)
                Text(
                  p.state,
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(8),
                    color: p.paid
                        ? AppColors.success
                        : AppColors.quietText,
                  ),
                ),
            ],
          ),
        ],
      ),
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
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: loud ? 12 : 10,
                fontWeight: loud ? FontWeight.w700 : FontWeight.w400,
                color: AppColors.heading,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: loud ? 17 : 11,
              fontWeight: loud ? FontWeight.w700 : FontWeight.w400,
              color: loud ? AppColors.primary : AppColors.body,
            ),
          ),
        ],
      ),
    );
  }
}

// التوقيعات

class _Signatures extends StatelessWidget {
  const _Signatures({required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Transform.rotate(
            angle: -0.06,
            child: _Stamp(
              signed: data.signed,
              number: data.number,
              date: data.signedAt ?? data.issuedAt,
            ),
          ),
        ),
        const SizedBox(height: 7.52),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // الورشة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 20.68,
                    child: CustomPaint(painter: _SignatureSquiggle()),
                  ),
                  Container(height: 0.94, color: AppColors.quietText),
                  const SizedBox(height: 3.01),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context).docForOmranSignature,
                          maxLines: 1,
                          style: _caption(context),
                        ),
                      ),
                      Text(
                        _date(
                            AppFormats.of(
                                AppLocalizations.of(context).localeName),
                            data.issuedAt?.toIso8601String()),
                        style: _caption(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s24),
            // العميل
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 20.68,
                    child: data.signed
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              data.signatureName.isEmpty
                                  ? '—'
                                  : data.signatureName,
                              style: TextStyle(
                                fontFamily: AppText.sans,
                                fontSize: context.sizes.f(13),
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  Container(height: 0.94, color: AppColors.quietText),
                  const SizedBox(height: 3.01),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context).docClientSignatureLabel,
                          maxLines: 1,
                          style: _caption(context),
                        ),
                      ),
                      Text(
                        data.signed
                            ? _date(
                                AppFormats.of(
                                    AppLocalizations.of(context).localeName),
                                data.signedAt?.toIso8601String())
                            : AppLocalizations.of(context).dateLabel,
                        style: _caption(context),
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

  TextStyle _caption(BuildContext context) => TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(8),
        color: AppColors.quietText,
      );
}

/// ختم العقد: إطار رفيع بزاوية خفيفة، والنص الحقيقي جوّه (الحالة + الرقم +
/// التاريخ). مش صورة ولا شعار.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.signed, required this.number, required this.date});

  final bool signed;
  final String number;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final ink = signed ? AppColors.primary : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s5),
      decoration: BoxDecoration(
        border: Border.all(color: ink, width: 1.4),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            signed
                ? AppLocalizations.of(context).docSignedStamp
                : AppLocalizations.of(context).docAwaitingSignature,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(9),
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            ltrIsolate(number.isEmpty ? '—' : number),
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(7.5),
              color: ink,
            ),
          ),
          Text(
            _date(AppFormats.of(AppLocalizations.of(context).localeName),
                date?.toIso8601String()),
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(7.5),
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignatureSquiggle extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.heading
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.78)
      ..cubicTo(size.width * 0.22, size.height * 0.18, size.width * 0.34,
          size.height * 0.95, size.width * 0.48, size.height * 0.45)
      ..cubicTo(size.width * 0.60, size.height * 0.05, size.width * 0.72,
          size.height * 0.80, size.width * 0.92, size.height * 0.55);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// التذييل

class _Foot extends StatelessWidget {
  const _Foot({required this.data});

  final ContractDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            data.companyName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(8),
              color: AppColors.quietText,
            ),
          ),
        ),
        Text(
          ltrIsolate(data.number.isEmpty ? '' : data.number),
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(8),
            color: AppColors.quietText,
          ),
        ),
      ],
    );
  }
}
