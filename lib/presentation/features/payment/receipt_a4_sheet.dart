// ورقة الإيصال A4: نفس بيانات شاشة الإيصال، بترتيب الورقة المطبوعة.
//
// بتترسم ويدجت عادي بمقاس A4 (٥٩٥×٨٤٢) وبعدين بتتحوّل صورة جوه الـPDF،
// عشان العربي يتشكّل صح (مكتبة الـPDF مش بتوصل الحروف).
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/tafqit.dart';
import '../../../core/theme/theme.dart';
import '../../../data/receipt_repository.dart';
import '../../../l10n/app_localizations.dart';

/// مقاس A4 بوحدات الـPDF (٧٢ نقطة/بوصة).
const double _n1 = 1;
const double _n10 = 10;
const double _n100 = 100;
const double _n12 = 12;
const double _n14 = 14;
const double _n16 = 16;
const double _n18 = 18;
const double _n19 = 19;
const double _n1_4 = 1.4;
const double _n2 = 2;
const double _n22 = 22;
const double _n28 = 28;
const double _n3 = 3;
const double _n30 = 30;
const double _n32 = 32;
const double _n4 = 4;
const double _n40 = 40;
const double _n6 = 6;
const double _n8 = 8;
const double _n9 = 9;
const Size kA4 = Size(595, 842);

/// الورقة اللي بتتصوّر في الـPDF: مرسومة بره الشاشة بمقاس A4 بالظبط.
///
/// العرض والطول مكتوبين على الـPositioned نفسه، فالورقة بتاخد قيود tight
/// بمقاس A4 مهما كان مقاس الشاشة. من غيرهم الـStack بيقيّدها بعرض الشاشة
/// وطول الجسم، فالورقة بتتقصّ من تحت (التوقيعات) والـPDF بيطلع مش A4.
class ReceiptA4Capture extends StatelessWidget {
  const ReceiptA4Capture({
    super.key,
    required this.boundaryKey,
    required this.receipt,
  });

  final GlobalKey boundaryKey;
  final PaymentReceipt receipt;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: -kA4.width - 40,
      top: 0,
      width: kA4.width,
      height: kA4.height,
      child: RepaintBoundary(
        key: boundaryKey,
        // الورقة المطبوعة مش بتكبر مع إعداد حجم الخط في التليفون.
        child: MediaQuery.withNoTextScaling(
          child: ReceiptA4Sheet(receipt: receipt),
        ),
      ),
    );
  }
}

class ReceiptA4Sheet extends StatelessWidget {
  const ReceiptA4Sheet({super.key, required this.receipt});

  final PaymentReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    final date = formats.date(receipt.paidAt ?? receipt.issuedAt);
    return Material(
      color: AppColors.surface,
      child: Container(
        width: kA4.width,
        height: kA4.height,
        color: AppColors.surface,
        padding: const EdgeInsetsDirectional.fromSTEB(_n40, _n32, _n40, _n28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // الترويسة: العنوان يمين واللوجو شمال.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.receiptTitle,
                        // ارتفاع السطر مثبّت على مقاس الورقة (٢٨/١٩) عشان
                        // الورقة ماتتحركش مع سلم التطبيق.
                        style: AppText.of(context).pageTitle.copyWith(
                          fontSize: _n22,
                          height: _n28 / _n19,
                          color: AppColors.heading,
                        ),
                      ),
                      const SizedBox(height: _n4),
                      Text(
                        l10n.receiptSubtitle,
                        style: AppPrint.of(
                          context,
                        ).note.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Image.asset('assets/brand/omran-lockup-dark.png', height: _n40),
              ],
            ),
            const SizedBox(height: _n14),
            Container(height: _n2, color: AppColors.glassGold),
            const SizedBox(height: _n14),
            // بلوك ٤ أعمدة.
            _Boxed(
              child: Row(
                children: [
                  _Cell(label: l10n.receiptNumber, value: receipt.receiptNo),
                  _Cell(label: l10n.orderNumberLabel, value: receipt.orderNumber),
                  _Cell(label: l10n.dateLabel, value: date),
                  _Cell(
                    label: l10n.statusTextLabel,
                    value: l10n.paidStatus,
                    valueColor: AppColors.deepSuccess,
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: _n14),
            // المبلغ والتفقيط.
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(_n18, _n16, _n18, _n14),
              decoration: BoxDecoration(
                color: AppColors.warmBg,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.amountPaid,
                          style: AppPrint.of(
                            context,
                          ).note.copyWith(color: AppColors.warm),
                        ),
                        const SizedBox(height: _n4),
                        Text(
                          formats.egp(receipt.amountEgp),
                          style: AppText.of(context).pageTitle.copyWith(
                            fontSize: _n30,
                            height: _n28 / _n19,
                            color: AppColors.heading,
                          ),
                        ),
                        const SizedBox(height: _n4),
                        Text(
                          formats.isArabic
                              ? tafqitEgp(receipt.amountEgp)
                              : tafqitEgpEn(receipt.amountEgp),
                          style: AppPrint.of(
                            context,
                          ).note.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: _n8),
            _Row(label: l10n.clientLabel, value: receipt.customerName),
            _Row(label: l10n.paymentKindLabel, value: _kindLabel(l10n, receipt.kind)),
            _Row(label: l10n.paymentMethodLabel, value: _methodLabel(l10n, receipt.method)),
            const SizedBox(height: _n14),
            // ملخص ٣ أعمدة.
            _Boxed(
              child: Row(
                children: [
                  _Cell(
                    label: l10n.orderTotalLabel,
                    value: formats.egp(receipt.orderTotalEgp),
                  ),
                  _Cell(
                    label: l10n.receiptPaidWithThis,
                    value: formats.egp(receipt.amountEgp),
                  ),
                  _Cell(
                    label: l10n.remainingAfterPayment,
                    value: formats.egp(receipt.orderRemainingEgp),
                    last: true,
                  ),
                ],
              ),
            ),
            const Spacer(),
            // ختم وتوقيع عمران + توقيع العميل.
            Row(
              children: [
                Expanded(
                  child: _SignatureBox(
                    label: l10n.receiptStampSignature,
                    stamp: true,
                  ),
                ),
                const SizedBox(width: _n16),
                Expanded(
                  child: _SignatureBox(label: l10n.docClientSignatureLabel),
                ),
              ],
            ),
            const SizedBox(height: _n12),
            Container(height: _n1, color: AppColors.hairline),
            const SizedBox(height: _n10),
            Text(
              l10n.receiptFooterNote,
              textAlign: TextAlign.center,
              style: AppPrint.of(
                context,
              ).note.copyWith(fontSize: _n9, color: AppColors.quieterText),
            ),
          ],
        ),
      ),
    );
  }

  static String _kindLabel(AppLocalizations l10n, String kind) =>
      switch (kind) {
        'deposit' => l10n.receiptKindFirst,
        'making' => l10n.receiptKindMaking,
        'delivery' => l10n.receiptKindDelivery,
        'balance' => l10n.receiptKindFinal,
        _ => l10n.receiptKindGeneric,
      };

  static String _methodLabel(AppLocalizations l10n, String? method) =>
      switch (method) {
        null || '' => l10n.notRecorded,
        'vodafone_cash' || 'vodafone' => l10n.payVodafoneCash,
        'instapay' => l10n.payInstapay,
        'cash' || 'cash_at_workshop' => l10n.cashMethod,
        'bank' || 'transfer' => l10n.bankTransfer,
        _ => method,
      };
}

/// صندوق بحد رفيع وحواف دايرة.
class _Boxed extends StatelessWidget {
  const _Boxed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _n8, vertical: _n12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: child,
    );
  }
}

/// خانة في شبكة: عنوان صغير فوق وقيمة تحته.
class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.value,
    this.valueColor,
    this.last = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final paper = AppPrint.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: _n8),
        decoration: BoxDecoration(
          border: last
              ? null
              : const BorderDirectional(
                  end: BorderSide(color: AppColors.hairline)),
        ),
        child: Column(
          children: [
            Text(label, style: paper.note.copyWith(color: AppColors.muted)),
            const SizedBox(height: _n3),
            Text(
              value,
              textAlign: TextAlign.center,
              style: paper.line.copyWith(color: valueColor ?? AppColors.heading),
            ),
          ],
        ),
      ),
    );
  }
}

/// صف بيان: العنوان يمين والقيمة شمال.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final paper = AppPrint.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: _n10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          Text(label, style: paper.note.copyWith(color: AppColors.muted)),
          const Spacer(),
          Text(value, style: paper.line.copyWith(color: AppColors.heading)),
        ],
      ),
    );
  }
}

/// ختم «مدفوعة» المائل.
class _Stamp extends StatelessWidget {
  const _Stamp();

  @override
  Widget build(BuildContext context) {
    final paper = AppPrint.of(context);
    return Transform.rotate(
      angle: -0.12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: _n10, vertical: _n6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: AppColors.warm, width: _n1_4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context).paidStatus,
              style: paper.line.copyWith(color: AppColors.warm),
            ),
            const SizedBox(height: _n2),
            Text(
              'OMRAN',
              style: paper.note.copyWith(fontSize: _n9, color: AppColors.warm),
            ),
          ],
        ),
      ),
    );
  }
}

/// مربع توقيع بإطار متقطع.
class _SignatureBox extends StatelessWidget {
  const _SignatureBox({required this.label, this.stamp = false});

  final String label;
  final bool stamp;

  @override
  Widget build(BuildContext context) {
    final paper = AppPrint.of(context);
    return Container(
      height: _n100,
      padding: const EdgeInsets.all(_n10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.oak400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: paper.note.copyWith(color: AppColors.muted)),
          if (stamp) ...[
            const Spacer(),
            const Align(alignment: Alignment.center, child: _Stamp()),
          ],
        ],
      ),
    );
  }
}
