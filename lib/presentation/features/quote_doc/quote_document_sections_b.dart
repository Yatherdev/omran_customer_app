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
    final color = kind == QuoteStampKind.approved ? AppColors.brandOrange : AppColors.primary;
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
        math.pi * 0.95, math.pi * 2.05, color, s * 0.065);
    // Centre stack: label, latin, date, number. Spaced so nothing overlaps.
    final tp = TextPainter(textDirection: TextDirection.rtl);

    void centre(String text, double fontSize, FontWeight weight, double dy,
        {String family = AppText.sans}) {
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

    // مقاسات نص الختم ثابتة (مش مشتقة من مقاسات خط الشاشة) عشان الختم
    // ما يكبرش مع تغيير الخط.
    centre(label, 13.6, FontWeight.w700, -s * 0.20);
    centre(ltrIsolate(date), 8.2, FontWeight.w400, s * 0.02);
    centre('رقم ${ltrIsolate(number)}', 8.2, FontWeight.w400, s * 0.13);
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
          fontFamily: AppText.sans,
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
