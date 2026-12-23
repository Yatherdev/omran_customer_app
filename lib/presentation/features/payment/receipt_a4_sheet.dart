// ورقة الإيصال A4: نفس بيانات شاشة الإيصال، بترتيب الورقة المطبوعة.
//
// بتترسم ويدجت عادي بمقاس A4 (٥٩٥×٨٤٢) وبعدين بتتحوّل صورة جوه الـPDF،
// عشان العربي يتشكّل صح (مكتبة الـPDF مش بتوصل الحروف).
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/tafqit.dart';
import '../../../core/theme/theme.dart';
import '../../../data/receipt_repository.dart';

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
    final date = formatDateAr(receipt.paidAt ?? receipt.issuedAt);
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
                        'إيصال دفع',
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
                        'دفعة على حساب طلب تصنيع',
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
                  _Cell(label: 'رقم الإيصال', value: receipt.receiptNo),
                  _Cell(label: 'رقم الطلب', value: receipt.orderNumber),
                  _Cell(label: 'التاريخ', value: date),
                  _Cell(
                    label: 'الحالة',
                    value: 'مدفوعة',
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
                          'المبلغ المدفوع',
                          style: AppPrint.of(
                            context,
                          ).note.copyWith(color: AppColors.warm),
                        ),
                        const SizedBox(height: _n4),
                        Text(
                          formatEgp(receipt.amountEgp),
                          style: AppText.of(context).pageTitle.copyWith(
                            fontSize: _n30,
                            height: _n28 / _n19,
                            color: AppColors.heading,
                          ),
                        ),
                        const SizedBox(height: _n4),
                        Text(
                          tafqitEgp(receipt.amountEgp),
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
            _Row(label: 'العميل', value: receipt.customerName),
            _Row(label: 'نوع الدفعة', value: _kindAr(receipt.kind)),
            _Row(label: 'طريقة الدفع', value: _methodAr(receipt.method)),
            const SizedBox(height: _n14),
            // ملخص ٣ أعمدة.
            _Boxed(
              child: Row(
                children: [
                  _Cell(
                    label: 'إجمالي الطلب',
                    value: formatEgp(receipt.orderTotalEgp),
                  ),
                  _Cell(
                    label: 'المدفوع بهذا الإيصال',
                    value: formatEgp(receipt.amountEgp),
                  ),
                  _Cell(
                    label: 'المتبقي بعد الدفعة',
                    value: formatEgp(receipt.orderRemainingEgp),
                    last: true,
                  ),
                ],
              ),
            ),
            const Spacer(),
            // ختم وتوقيع عمران + توقيع العميل.
            Row(
              children: [
                const Expanded(
                  child: _SignatureBox(label: 'ختم وتوقيع عمران', stamp: true),
                ),
                const SizedBox(width: _n16),
                const Expanded(child: _SignatureBox(label: 'توقيع العميل')),
              ],
            ),
            const SizedBox(height: _n12),
            Container(height: _n1, color: AppColors.hairline),
            const SizedBox(height: _n10),
            Text(
              'إيصال إلكتروني صادر من تطبيق عمران، مش فاتورة ضريبية.',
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

  static String _kindAr(String kind) => switch (kind) {
    'deposit' => 'الدفعة الأولى',
    'making' => 'دفعة التصنيع',
    'delivery' => 'دفعة التسليم',
    'balance' => 'الدفعة النهائية',
    _ => 'دفعة',
  };

  static String _methodAr(String? method) => switch (method) {
    null || '' => 'مش متسجلة',
    'vodafone_cash' || 'vodafone' => 'فودافون كاش',
    'instapay' => 'إنستاباي',
    'cash' || 'cash_at_workshop' => 'كاش',
    'bank' || 'transfer' => 'تحويل بنكي',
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
            Text('مدفوعة', style: paper.line.copyWith(color: AppColors.warm)),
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
