import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';

/// صفحة «شروط العقد» — شاشة كاملة، بنفس تصميم الاتجاه المعتمد.
///
/// نص البنود هو نفسه اللي جاي من العقد (`quote_terms_ar`) بالحرف: الصفحة
/// بتقسّمه سطور مرقّمة وتنسّقه بس، ومابتغيّرش كلمة. عناوين المجموعات
/// الخمسة عرضية (تنسيق) ومش جزء من النص.
class ContractTermsScreen extends StatelessWidget {
  const ContractTermsScreen({
    super.key,
    required this.terms,
    this.orderNumber,
  });

  /// نص البنود زي ما هو من العقد.
  final String terms;

  /// رقم الطلب اللي بيتكتب تحت العنوان («١٩ بندًا · OM-001158»).
  final String? orderNumber;

  /// عناوين المجموعات: العنوان وأول بند فيه. عرضية بس.
  static const List<({int from, String title})> groups =
      <({int from, String title})>[
    (from: 1, title: 'العرض والسعر'),
    (from: 5, title: 'التعديلات والدفع'),
    (from: 8, title: 'التنفيذ والتسليم'),
    (from: 13, title: 'الاستلام والضمان'),
    (from: 16, title: 'الإلغاء والملكية'),
  ];

  @override
  Widget build(BuildContext context) {
    final clauses = parseClauses(terms);
    final head = <String>[
      if (clauses.isNotEmpty) '${arDigits(clauses.length)} بندًا',
      if ((orderNumber ?? '').trim().isNotEmpty) orderNumber!.trim(),
    ].join(' · ');

    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: Column(
          children: [
            // الشريط العلوي: زرار رجوع مربع والعنوان في النص.
            SizedBox(
              height: AppSize.header,
              child: Stack(
                alignment: AlignmentDirectional.center,
                children: [
                  // مسافة على الاتجاهين بعرض الزرار، فالعنوان في نص الشاشة
                  // ومش بيتغطى على الزرار.
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.screenPadding + 34 + AppSpace.s8,
                    ),
                    child: Text(
                      'شروط العقد',
                      textAlign: TextAlign.center,
                      style: AppText.of(context)
                          .sectionTitle
                          .copyWith(color: AppColors.heading),
                    ),
                  ),
                  PositionedDirectional(
                    start: AppSpace.screenPadding,
                    child: _SquareBack(onTap: () => Navigator.of(context).maybePop()),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.screenPadding,
                  AppSpace.s8,
                  AppSpace.screenPadding,
                  AppSpace.s24,
                ),
                children: [
                  Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpace.s18,
                      AppSpace.s16,
                      AppSpace.s18,
                      AppSpace.s18,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // الشريط النحاسي: قصير، على أول الكارت.
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            width: 44,
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.s14),
                        Text(
                          'بنود العقد',
                          style: AppText.of(context)
                              .pageTitle
                              .copyWith(color: AppColors.heading),
                        ),
                        if (head.isNotEmpty) ...[
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            head,
                            style: AppText.of(context)
                                .caption
                                .copyWith(color: AppColors.muted),
                          ),
                        ],
                        const SizedBox(height: AppSpace.s16),
                        for (final clause in clauses) ...[
                          if (_groupFor(clause.number) case final String g)
                            _GroupHeading(title: g),
                          _ClauseRow(clause: clause),
                        ],
                        if (clauses.isEmpty)
                          Text(
                            'البنود متسجلة في العقد. أي استفسار كلّم الورشة.',
                            style: AppText.of(context)
                                .body
                                .copyWith(color: AppColors.muted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // «أوافق» ثابت تحت في مساحة آمنة، والنص بيسكرول فوقه.
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.screenPadding,
                    AppSpace.s12,
                    AppSpace.screenPadding,
                    AppSpace.s12,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onAccent,
                        minimumSize: const Size.fromHeight(AppSize.button),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.button),
                        ),
                      ),
                      child: Text(
                        'أوافق',
                        style: AppText.of(context)
                            .button
                            .copyWith(color: AppColors.onAccent),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// عنوان المجموعة اللي البند ده بيبدأ عندها، أو null.
  String? _groupFor(int number) {
    for (final g in groups) {
      if (g.from == number) return g.title;
    }
    return null;
  }
}

/// زرار رجوع مربع بحدود، زي التصميم.
class _SquareBack extends StatelessWidget {
  const _SquareBack({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'رجوع',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Icon(
            // RTL: الشيفرون بيتقلب مع الاتجاه، فبيرسم «رجوع» ناحية اليمين.
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_right
                : Icons.chevron_left,
            size: AppIconSize.md,
            color: AppColors.heading,
          ),
        ),
      ),
    );
  }
}

/// عنوان مجموعة: خط على الاتجاهين والعنوان في النص.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s2,
        AppSpace.s14,
        AppSpace.s2,
        AppSpace.s10,
      ),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.hairline, height: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
            child: Text(
              title,
              style: AppText.of(context).caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.hairline, height: 1)),
        ],
      ),
    );
  }
}

/// بند واحد: رقمه في الهامش على اليمين، ونصه بعده، وأول جزء منه (قبل النقطتين)
/// غامق زي التصميم. النص نفسه ما بيتغيّرش.
class _ClauseRow extends StatelessWidget {
  const _ClauseRow({required this.clause});
  final Clause clause;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final label = clause.label;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              arDigits(clause.number),
              textAlign: TextAlign.center,
              style: text.body.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (label != null)
                    TextSpan(
                      text: label,
                      style: text.body.copyWith(
                        color: AppColors.heading,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  TextSpan(
                    text: clause.rest,
                    style: text.body.copyWith(color: AppColors.body),
                  ),
                ],
              ),
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}

/// بند بعد التقسيم: رقمه، والجزء الغامق (قبل النقطتين) لو موجود، والباقي.
class Clause {
  const Clause({required this.number, required this.label, required this.rest});

  final int number;
  final String? label;
  final String rest;
}

const _ordinals = '٠١٢٣٤٥٦٧٨٩';

int _arDigitValue(String c) {
  final i = _ordinals.indexOf(c);
  if (i >= 0) return i;
  return int.tryParse(c) ?? 0;
}

/// تقسيم نص البنود لبنود مرقّمة. النص نفسه ما بيتغيّرش: بنشيل رقم البند
/// من أوله (اللي هو ترقيم) وبنسيبه معروض في الهامش.
List<Clause> parseClauses(String raw) {
  final out = <Clause>[];
  final numberPattern = RegExp(r'^([٠-٩0-9]{1,2})\s*[.،]\s*');
  for (final line in raw.split('\n')) {
    final text = line.trim();
    if (text.isEmpty) continue;
    final m = numberPattern.firstMatch(text);
    var body = text;
    var number = out.length + 1;
    if (m != null) {
      number = m.group(1)!.split('').fold<int>(
            0,
            (acc, c) => acc * 10 + _arDigitValue(c),
          );
      body = text.substring(m.end).trim();
    }
    // الجزء اللي قبل أول نقطتين هو اسم البند (بيتعرض غامق بس).
    String? label;
    var rest = body;
    final colon = body.indexOf(':');
    if (colon > 0 && colon <= 24) {
      label = body.substring(0, colon + 1);
      rest = body.substring(colon + 1);
    }
    out.add(Clause(number: number, label: label, rest: rest));
  }
  return out;
}
