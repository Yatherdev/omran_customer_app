part of 'quote_document.dart';


// سجل العروض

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
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(8.44),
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
                          'عن عمران — التوقيع',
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
            const SizedBox(width: 24),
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
                          'توقيع العميل — الموافقة',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(8),
                            color: AppColors.quietText,
                          ),
                        ),
                      ),
                      Text(
                        'التاريخ',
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
    final label = approved ? 'معتمد' : 'عرض سعر';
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
          // الصورة فيها رقم وتاريخ تصميم مطبوعين في وسطها، فبنغطي الوسط
          // بدايرة بلون الورق ونكتب فوقها القيم الحقيقية.
          Container(
            width: size * 0.60,
            height: size * 0.60,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
          ),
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
                    'رقم ${quoteOfferNoAr(offerNumber)}',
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
          height: 12.22,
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
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(6.4),
                color: AppColors.quietText,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          'صفحة ${toArabicDigits('${d.pageNumber}')} من ${toArabicDigits('${d.pageCount}')}',
          maxLines: 1,
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(6.4),
            color: AppColors.quietText,
          ),
        ),
      ],
    );
  }
}
