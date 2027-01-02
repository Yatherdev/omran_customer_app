part of 'quote_document.dart';


// سجل العروض

class _HistoryLine extends StatelessWidget {
  const _HistoryLine({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    // The sheet labels the same line differently once the quote is approved.
    final l10n = AppLocalizations.of(context);
    final label = data.isApproved ? l10n.docPreviousOffers : l10n.docOfferHistory;
    final parts = [
      for (final h in data.history)
        '${quoteOfferNoAr(h.offerNumber)} (${h.statusLabel(l10n)})',
    ];
    return Text(
      '$label${parts.join('  ·  ')}',
      textAlign: TextAlign.start,
      style: TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(9),
        height: 1.504,
        color: AppColors.quietText,
      ),
    );
  }
}

// التوقيع + الأختام

class _SignatureRow extends StatelessWidget {
  const _SignatureRow({required this.data});

  final QuoteDocumentData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // الختم فوق صف التوقيعات، متوسّط على الفراغ بين الخليتين.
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
        const SizedBox(height: 7.52),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Right cell: عن عمران — التوقيع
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
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(8),
                            color: AppColors.quietText,
                          ),
                        ),
                      ),
                      Directionality(textDirection: TextDirection.ltr, child:
                        Text(
                          quoteDateAr(data.issuedAt),
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(8),
                            color: AppColors.quietText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s24),
            // Left cell: توقيع العميل — الموافقة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16.54),
                  Container(height: 0.94, color: AppColors.quietText),
                  const SizedBox(height: 3.01),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context).docClientSignature,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(8),
                            color: AppColors.quietText,
                          ),
                        ),
                      ),
                      Text(
                        AppLocalizations.of(context).docDate('').trim(),
                        style: TextStyle(
                          fontFamily: AppText.sans,
                          fontSize: context.sizes.f(8),
                          color: AppColors.quietText,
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
      ..color = AppColors.heading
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

// الختم

enum QuoteStampKind { quotation, approved }

/// الختم: صورة الحلقة المعتمدة من assets، والنص الحقيقي (الحالة + التاريخ +
/// رقم العرض) بيتكتب فوقها بمقاسات ثابتة من التصميم، مش من مقاسات الخط.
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

  /// تاريخ الختم القصير زي الورقة المعتمدة: ١٦/١٢/٢٦.
  String get _date {
    final d = issuedAt;
    if (d == null) return '—';
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = (d.year % 100).toString().padLeft(2, '0');
    return arDigits('$day/$month/$year');
  }

  @override
  Widget build(BuildContext context) {
    final approved = kind == QuoteStampKind.approved;
    final color = approved ? AppColors.brandOrange : AppColors.primary;
    final label = approved
        ? AppLocalizations.of(context).docStatusAccepted
        : AppLocalizations.of(context).docTitle;
    final seal = approved
        ? 'assets/brand/seal-quote-approved.png'
        : 'assets/brand/seal-quote-pending.png';

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(seal, width: size, height: size, fit: BoxFit.contain),
          SizedBox(
            width: size * 0.54,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: size * 0.135,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                Container(width: size * 0.24, height: 0.8, color: color),
                SizedBox(height: size * 0.03),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _date,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: size * 0.088,
                      height: 1.4,
                      color: color,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppLocalizations.of(context).docSealNumber(
                      quoteSealNo(
                        AppFormats.of(
                          AppLocalizations.of(context).localeName,
                        ),
                        offerNumber,
                        issuedAt,
                      ),
                    ),
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: size * 0.088,
                      height: 1.4,
                      color: color,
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

// الفوتر

class _Footer extends StatelessWidget {
  const _Footer({
    required this.data,
    this.pageNumber,
    this.pageCount,
  });

  final QuoteDocumentData data;
  final int? pageNumber;
  final int? pageCount;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final phones = [
      if (d.companyPhone1.isNotEmpty) ltrIsolate(d.companyPhone1),
      if (d.companyPhone2.isNotEmpty) ltrIsolate(d.companyPhone2),
    ].join(' / ');
    // اسم الشركة مش هنا: بيظهر مرة واحدة في الترويسة. الفوتر: العنوان
    // والتليفون بس، بنفس الفواصل.
    final line = d.companyAddressFor(AppLocalizations.of(context)) +
        (phones.isEmpty
            ? ''
            : AppLocalizations.of(context).docPhoneSuffix(phones));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // اللوجو في الترويسة بس؛ الفوتر: العنوان والتليفون ورقم الصفحة.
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
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(8),
                color: AppColors.quietText,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s6),
        // رقم الصفحة بيتحط في الـPDF لكل صفحة لوحدها؛ الورقة على الشاشة
        // ورقة واحدة، فمفيش رقم هنا.
        if (pageNumber != null)
          Text(
            AppLocalizations.of(context).docPageOf(
              AppFormats.of(AppLocalizations.of(context).localeName)
                  .digits('$pageNumber'),
              AppFormats.of(AppLocalizations.of(context).localeName)
                  .digits('${pageCount ?? pageNumber}'),
            ),
            maxLines: 1,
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
