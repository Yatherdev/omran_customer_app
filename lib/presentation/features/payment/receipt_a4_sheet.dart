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
const Size kA4 = Size(595, 842);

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
        padding: const EdgeInsets.fromLTRB(40, 32, 40, 28),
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
                        style: AppText.of(context).pageTitle.copyWith(
                          fontSize: 22,
                          color: AppColors.heading,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'دفعة على حساب طلب تصنيع',
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Image.asset('assets/brand/omran-lockup-dark.png', height: 40),
              ],
            ),
            const SizedBox(height: 14),
            Container(height: 2, color: AppColors.glassGold),
            const SizedBox(height: 14),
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
            const SizedBox(height: 14),
            // المبلغ والتفقيط.
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(
                color: AppColors.warmBg,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Row(
                children: [
                  const _Stamp(),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'المبلغ المدفوع',
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.warm),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatEgp(receipt.amountEgp),
                          style: AppText.of(context).pageTitle.copyWith(
                            fontSize: 30,
                            color: AppColors.heading,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tafqitEgp(receipt.amountEgp),
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _Row(label: 'العميل', value: receipt.customerName),
            _Row(label: 'نوع الدفعة', value: _kindAr(receipt.kind)),
            _Row(label: 'طريقة الدفع', value: _methodAr(receipt.method)),
            const SizedBox(height: 14),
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
                const SizedBox(width: 16),
                const Expanded(child: _SignatureBox(label: 'توقيع العميل')),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 1, color: AppColors.hairline),
            const SizedBox(height: 10),
            Text(
              'إيصال إلكتروني صادر من تطبيق عمران، مش فاتورة ضريبية.',
              textAlign: TextAlign.center,
              style: AppText.of(
                context,
              ).caption.copyWith(fontSize: 9, color: AppColors.quieterText),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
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
    final text = AppText.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(left: BorderSide(color: AppColors.hairline)),
        ),
        child: Column(
          children: [
            Text(label, style: text.caption.copyWith(color: AppColors.muted)),
            const SizedBox(height: 3),
            Text(
              value,
              textAlign: TextAlign.center,
              style: text.body.copyWith(color: valueColor ?? AppColors.heading),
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
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          Text(label, style: text.caption.copyWith(color: AppColors.muted)),
          const Spacer(),
          Text(value, style: text.body.copyWith(color: AppColors.heading)),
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
    final text = AppText.of(context);
    return Transform.rotate(
      angle: -0.12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: AppColors.warm, width: 1.4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('مدفوعة', style: text.body.copyWith(color: AppColors.warm)),
            const SizedBox(height: 2),
            Text(
              'OMRAN',
              style: text.caption.copyWith(fontSize: 9, color: AppColors.warm),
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
    final text = AppText.of(context);
    return Container(
      height: 100,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.oak400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.caption.copyWith(color: AppColors.muted)),
          if (stamp) ...[
            const Spacer(),
            const Align(alignment: Alignment.center, child: _Stamp()),
          ],
        ],
      ),
    );
  }
}
