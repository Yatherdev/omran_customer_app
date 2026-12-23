part of 'quote_document.dart';

// letterhead
//
// ترويسة مستند: اللوجو واسم الشركة على اليمين ورقم العرض والتاريخ على الشمال،
// وتحتها «عرض سعر» في نص الورقة بين خطين رفيعين. المسافات مضاعفات ٤.

class _Header extends StatelessWidget {
  const _Header({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // اليمين: اللوجو، وتحته سطر واحد باسم الشركة.
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/brand/omran-lockup-dark.png',
                  height: 30,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 4),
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
            const SizedBox(width: 12),
            // الشمال: رقم العرض والتاريخ، سطر لكل واحد.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'رقم العرض ${quoteOfferNoAr(data.offerNumber)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _metaStyle(context),
                  ),
                  if (data.issuedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'التاريخ ${quoteDateAr(data.issuedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _metaStyle(context),
                    ),
                  ],
                  if (data.validUntil != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'الصلاحية حتى '
                      '${ltrIsolate(quoteDateFromIsoAr(data.validUntil!))}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _metaStyle(context),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // عنوان المستند في النص، وخط رفيع على كل جنب على منتصف ارتفاعه.
        Row(
          children: [
            const Expanded(child: _TitleRule()),
            const SizedBox(width: 12),
            Text(
              'عرض سعر',
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(19),
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: _TitleRule()),
          ],
        ),
        // ختم درجة التسعير: تحت عنوان الورقة وفي نصها — زي ختم الورقة،
        // صغير وهادي، وبيبان على الورقة والـPDF بنفس الشكل.
        if (data.confidenceAr.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(
            child: _ConfidenceStamp(
              text: data.confidenceAr,
              estimate: data.pricingConfidence == 'estimate',
            ),
          ),
        ],
      ],
    );
  }

  TextStyle _metaStyle(BuildContext context) => TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(9),
        color: AppColors.quietText,
      );
}

/// ختم درجة التسعير على الورقة: دايرة رفيعة ونص صغير جوّاها، بنفس حبر ختم
/// الورقة — مش شيب ولا بادج. التقديري حبره نحاسي عشان يبان إنه مش نهائي.
class _ConfidenceStamp extends StatelessWidget {
  const _ConfidenceStamp({required this.text, required this.estimate});

  final String text;
  final bool estimate;

  /// قطر الختم بوحدات التصميم — صغير عشان ما يزنقش العنوان ولا التواريخ.
  static const double _diameter = 54;

  @override
  Widget build(BuildContext context) {
    final ink = estimate ? AppColors.warning : AppColors.primary;
    return Container(
      width: _diameter,
      height: _diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ink, width: 1.1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(8),
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// الخط الرفيع اللي على جنب عنوان المستند.
class _TitleRule extends StatelessWidget {
  const _TitleRule();

  @override
  Widget build(BuildContext context) {
    return Container(height: 0.94, color: AppColors.rowLine);
  }
}

// section label with its rule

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
        const SizedBox(width: 8),
        Expanded(child: Container(height: 0.94, color: AppColors.rowLine)),
      ],
    );
  }
}

// مقاسات بلوك بيانات العرض (وحدات تصميم، بتتحوّل بـsizes.f وقت الرسم).
const double _kDocHead = 13;
const double _kDocValue = 10.5;

// بيانات العرض: عمودين — العميل يمين والعرض شمال.

class _OfferData extends StatelessWidget {
  const _OfferData({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // عنوانين الأعمدة، وبعدهم خط فاصل بعرض الورقة كله.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _head(context, 'بيانات العميل')),
            const SizedBox(width: 24),
            Expanded(child: _head(context, 'بيانات العرض')),
          ],
        ),
        const SizedBox(height: 4),
        Container(height: 0.94, color: AppColors.rowLine),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // اليمين: بيانات العميل.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(context, 'الاسم', data.clientName),
                  _line(context, 'الموبايل',
                      data.clientPhone.isEmpty
                          ? ''
                          : toArabicDigits(data.clientPhone),
                      ltr: true),
                  _line(context, 'العنوان', data.clientAddress),
                ],
              ),
            ),
            const SizedBox(width: 24),
            // الشمال: بيانات العرض.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(context, 'الوحدة', data.roomName),
                  _line(context, 'مدة التنفيذ', data.executionPeriod),
                  _line(context, 'الضمان', data.warranty),
                  _line(context, 'الدفعات', data.payments),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _head(BuildContext context, String t) => Padding(
        padding: EdgeInsets.zero,
        child: Text(
          t,
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(_kDocHead),
            fontWeight: FontWeight.w700,
            color: AppColors.heading,
          ),
        ),
      );

  /// سطر: الليبل صغير رمادي على اليمين، والقيمة غامقة على الشمال،
  /// وفاصل رفيع تحت السطر بس — مفيش مربعات ولا خلفيات.
  Widget _line(
    BuildContext context,
    String label,
    String value, {
    bool ltr = false,
    String? note,
  }) {
    final v = value.trim();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: const BoxDecoration(
        border: Border(
            bottom: BorderSide(color: AppColors.sheetBorder, width: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          // الليبل بياخد أقصى عرض محدود عشان ما يزنقش القيمة.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 70),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(_kDocValue),
                fontWeight: FontWeight.w400,
                color: AppColors.quietText,
              ),
            ),
          ),
          const SizedBox(width: 8),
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
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (note != null) ...[
                        Text(
                          note,
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            // نفس مقاس القيمة بالظبط؛ الفرق لون ووزن بس.
                            fontSize: context.sizes.f(_kDocValue),
                            fontWeight: FontWeight.w400,
                            color: AppColors.warm,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          ltr ? ltrIsolate(v) : v,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(_kDocValue),
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: AppColors.heading,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// البنود: الاسم يمين، البيان في الوسط باهت، السعر شمال

class _Items extends StatelessWidget {
  const _Items({required this.items, required this.total});

  final List<QuoteDocLine> items;
  final double total;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      // A quote with no lines prints one line for the total, never a blank box.
      return _row(
        context,
        title: 'عرض السعر',
        basis: '',
        amount: total,
        last: true,
      );
    }
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          _row(
            context,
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
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              title,
              textAlign: TextAlign.start,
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
            flex: 6,
            child: Text(
              basis,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(9),
                height: 1.316,
                color: AppColors.quietText,
              ),
            ),
          ),
          SizedBox(
            width: 78,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                quoteNumAr(amount),
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(10.5),
                  fontWeight: FontWeight.w400,
                  color: AppColors.heading,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// الخامات المستخدمة: الخامة · الكود · النوع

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
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(9),
              color: AppColors.quietText,
            ),
          ),
        ),
        const SizedBox(height: 3.01),
        Container(height: 0.94, color: AppColors.sheetBorder),
        _row(context, null),
        for (final m in materials) _row(context, m),
        Container(height: 0.94, color: AppColors.sheetBorder),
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
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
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
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                header ? 'النوع' : (m.kind.isEmpty ? '—' : m.kind),
                textAlign: TextAlign.end,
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
  fontFamily: AppText.sans,
  fontSize: context.sizes.f(9),
  fontWeight: FontWeight.w600,
  color: AppColors.quietText,
);

TextStyle _mBody(BuildContext context) => TextStyle(
  fontFamily: AppText.sans,
  fontSize: context.sizes.f(9),
  color: AppColors.heading,
);

// إجمالي الوحدة + المقدم + الباقي

class _Totals extends StatelessWidget {
  const _Totals({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Column(
      children: [
        Container(height: 1.316, color: AppColors.primary),
        const SizedBox(height: 4.51),
        _line(
          context,
          label: 'إجمالي الوحدة',
          value: quoteMoneyAr(d.total),
          loud: true,
        ),
        if (d.hasSplit) ...[
          _line(
            context,
            label:
                'الدفعة الأولى عند الاعتماد (${quotePercentAr(d.payFirstPercent)})',
            value: quoteMoneyAr(d.payFirstEgp),
          ),
          _line(
            context,
            label:
                'الدفعة الثانية وقت التصنيع (${quotePercentAr(d.payMakingPercent)})',
            value: quoteMoneyAr(d.payMakingEgp),
          ),
          _line(
            context,
            label:
                'الدفعة الثالثة عند التسليم (${quotePercentAr(d.payDeliveryPercent)})',
            value: quoteMoneyAr(d.payDeliveryEgp),
            last: true,
          ),
        ] else ...[
          if (d.depositEgp != null)
            _line(
              context,
              label: 'المقدم المطلوب (${quotePercentAr(d.depositPercent)})',
              value: quoteMoneyAr(d.depositEgp),
            ),
          if (d.balanceEgp != null)
            _line(
              context,
              label: 'الباقي بعد المقدم',
              value: quoteMoneyAr(d.balanceEgp),
              last: true,
            ),
        ],
      ],
    );
  }


/// Noto بيحط فراغ واسع حوالين الأقواس وعلامة النسبة، فبنقرّب الحروف في الجزء
/// اللي بين الأقواس بس — النص نفسه زي التصميم بالحرف.
InlineSpan _percentLabelSpan(String label, TextStyle style) {
  final match = RegExp(r'\([^)]*٪\)').firstMatch(label);
  if (match == null) return TextSpan(text: label, style: style);
  final before = label.substring(0, match.start);
  final group = label.substring(match.start, match.end);
  final after = label.substring(match.end);
  return TextSpan(
    style: style,
    children: <InlineSpan>[
      if (before.isNotEmpty) TextSpan(text: before),
      TextSpan(text: group, style: style.copyWith(letterSpacing: -0.8)),
      if (after.isNotEmpty) TextSpan(text: after),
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
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              _percentLabelSpan(
                label,
                TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: loud ? 12 : 10,
                  fontWeight: loud ? FontWeight.w700 : FontWeight.w400,
                  color: AppColors.heading,
                ),
              ),
              textAlign: TextAlign.start,
            ),
          ),
          // من غير فرض اتجاه: المبلغ بيترسم في سياق عربي زي باقي الشاشات.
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

// الشروط الستة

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
                  width: 14,
                  child: Text(
                    // أرقام عربي-هندية، وبنفس مقاس نص البند عشان تبان
                    // أرقام عربية مش لاتينية على المقاس الصغير.
                    toArabicDigits('${i + 1}'),
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9),
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    terms[i],
                    textAlign: TextAlign.start,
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
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(9),
            fontWeight: FontWeight.w600,
            height: 1.504,
            color: AppColors.heading,
          ),
        ),
        Expanded(
          child: Text(
            text,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(9),
              height: 1.457,
              color: AppColors.quieterText,
            ),
          ),
        ),
      ],
    );
  }
}