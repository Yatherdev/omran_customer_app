// مكوّنات مشتركة لشاشات عرض السعر: الكروت، الصفوف، الشرائح، الأزرار،
// شريط الملاحظة، والخطوات المرقّمة.
//
// الأرقام والتواريخ والختم مش هنا: التطبيق عنده مصدر واحد ليهم في
// quote_document.dart (quoteNumAr / quoteMoneyAr / quotePercentAr /
// quoteDateFromIsoAr / quoteOfferNoAr / QuoteStamp)، والشاشات بتستعملهم
// زي ما هما. مفيش تنسيق أرقام بيتكتب مرتين.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../core/json_num.dart';


/// كارت أبيض بحواف مستديرة على أرضية الصفحة.
class QuoteCard extends StatelessWidget {
  const QuoteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: child,
    );
  }
}

/// صف «عنوان / قيمة» — العنوان على اليمين والقيمة على الشمال.
class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueWeight = FontWeight.w700,
    this.divider = false,
    this.labelSize = 11,
    this.valueSize = 11.5,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final FontWeight valueWeight;
  final bool divider;
  final double labelSize;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (divider)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 9),
            child: Divider(height: 1, thickness: 1, color: AppColors.rowLine),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: labelSize,
                  color: AppColors.quietText,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              value,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: valueSize,
                fontWeight: valueWeight,
                color: valueColor ?? AppColors.heading,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// عنوان صغير فوق مبلغ كبير.
class QuoteAmountBlock extends StatelessWidget {
  const QuoteAmountBlock({
    super.key,
    required this.label,
    required this.amount,
    this.amountSize = 26,
    this.color = AppColors.primary,
  });

  final String label;
  final num? amount;
  final double amountSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(10),
            color: AppColors.quietText,
          ),
        ),
        const SizedBox(height: 2),
        // قاعدة المبلغ: رقم + مسافة غير قابلة للكسر + «ج.م» في نص واحد،
        // فمستحيل ينفصلوا على سطرين. FittedBox بيصغّرهم لو الكارت ضيق.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            formatEgp(amount),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: amountSize,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}


enum QuoteChipTone { ok, approved, muted, warn, outline }

class QuoteChip extends StatelessWidget {
  const QuoteChip({
    super.key,
    required this.label,
    this.tone = QuoteChipTone.outline,
    this.dot = false,
  });

  final String label;
  final QuoteChipTone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    switch (tone) {
      case QuoteChipTone.ok:
        bg = AppColors.successTint;
        fg = AppColors.deepSuccess;
        border = AppColors.successBorder;
      case QuoteChipTone.approved:
        bg = AppColors.approvedTint;
        fg = AppColors.brandOrange;
        border = AppColors.approvedBorder;
      case QuoteChipTone.muted:
        bg = AppColors.cardTop;
        fg = AppColors.quieterText;
        border = AppColors.hairline;
      case QuoteChipTone.warn:
        bg = AppColors.warningTint;
        fg = AppColors.warning;
        border = AppColors.warningBorder;
      case QuoteChipTone.outline:
        bg = Colors.transparent;
        fg = AppColors.quietText;
        border = AppColors.quietLine;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(shape: BoxShape.circle, color: fg),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(9.5),
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}


class QuotePrimaryButton extends StatelessWidget {
  const QuotePrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: Material(
        color: enabled ? AppColors.primary : AppColors.cardTop,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(13),
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onDarkSoft,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(15),
                      fontWeight: FontWeight.w700,
                      color: enabled ? AppColors.onDarkSoft : AppColors.quieterText,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class QuoteGhostButton extends StatelessWidget {
  const QuoteGhostButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(12.5),
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
        ),
      ),
    );
  }
}

/// لينك نصّي صغير جوه كارت أو تحت زرار.
class QuoteTextLink extends StatelessWidget {
  const QuoteTextLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(11.5),
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }
}


/// شريط ملاحظة صغير (صلاحية العرض، تنبيه، إلخ).
class QuoteNoteBar extends StatelessWidget {
  const QuoteNoteBar({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            icon ?? Icons.schedule,
            size: 15,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(10.5),
                height: 1.6,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// خطوات مرقّمة — «اللي هيحصل بعد كده».
class QuoteSteps extends StatelessWidget {
  const QuoteSteps({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 19,
                  height: 19,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      quoteNumAr(i + 1),
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(9.5),
                        fontWeight: FontWeight.w700,
                        color: AppColors.onDarkSoft,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      items[i],
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(11.5),
                        height: 1.6,
                        color: AppColors.body,
                      ),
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


class QuoteLoading extends StatelessWidget {
  const QuoteLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(40),
        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
      ),
    );
  }
}

class QuoteErrorView extends StatelessWidget {
  const QuoteErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'مش قادرين نحمّل العرض دلوقتي',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(14),
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: onRetry, child: const Text('جرّب تاني')),
          ],
        ),
      ),
    );
  }
}


/// الدفعات التلاتة: عند الاعتماد، وقت التصنيع، عند التسليم.
/// النسب بتيجي من العرض زي ما الموظف كتبها، ومفيش نسبة افتراضية هنا.
class QuotePaymentStages extends StatelessWidget {
  const QuotePaymentStages({
    super.key,
    required this.firstPercent,
    required this.firstAmount,
    required this.makingPercent,
    required this.makingAmount,
    required this.deliveryPercent,
    required this.deliveryAmount,
    this.dueNow = 0,
  });

  final int? firstPercent;
  final double? firstAmount;
  final int? makingPercent;
  final double? makingAmount;
  final int? deliveryPercent;
  final double? deliveryAmount;

  /// رقم الدفعة المطلوبة دلوقتي (١ = الأولى). صفر = مفيش تحديد.
  final int dueNow;

  @override
  Widget build(BuildContext context) {
    final rows = <({int no, String label, int? percent, double? amount})>[
      (
        no: 1,
        label: 'الدفعة الأولى — عند الاعتماد',
        percent: firstPercent,
        amount: firstAmount,
      ),
      (
        no: 2,
        label: 'الدفعة الثانية — وقت التصنيع',
        percent: makingPercent,
        amount: makingAmount,
      ),
      (
        no: 3,
        label: 'الدفعة الثالثة — عند التسليم',
        percent: deliveryPercent,
        amount: deliveryAmount,
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              border: i == rows.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: AppColors.rowLine)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // النسبة جنب اسم الدفعة على اليمين، مش مرمية تحت المبلغ.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              rows[i].label,
                              style: TextStyle(
                                fontFamily: AppText.sans,
                                fontSize: context.sizes.f(11.5),
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            quotePercentAr(rows[i].percent),
                            style: TextStyle(
                              fontFamily: AppText.sans,
                              fontSize: context.sizes.f(11.5),
                              fontWeight: FontWeight.w600,
                              color: AppColors.quietText,
                            ),
                          ),
                        ],
                      ),
                      if (rows[i].no == dueNow) ...[
                        const SizedBox(height: 4),
                        const QuoteChip(
                          label: 'المطلوب دلوقتي',
                          tone: QuoteChipTone.ok,
                          dot: true,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  quoteMoneyAr(rows[i].amount),
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(13),
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}


/// صف واحد من سجل عروض الطلب، زي ما `get_quote_history` بيرجعه.
class QuoteHistoryRow {
  const QuoteHistoryRow({
    required this.quoteId,
    required this.versionId,
    required this.offerNumber,
    required this.roomName,
    required this.versionNo,
    required this.status,
    required this.issuedAt,
    required this.validUntil,
    required this.total,
    required this.isCurrent,
    required this.cancelledReason,
  });

  /// العرض اللي النسخة دي بتاعته. الطلب ممكن يكون فيه عرض لكل أوضة،
  /// وكل عرض ليه نسخ — القايمة بتعدّ العروض مش النسخ.
  final String quoteId;
  final String versionId;
  final String offerNumber;
  final String roomName;
  final int versionNo;
  final String status;
  final DateTime? issuedAt;
  final String? validUntil;
  final double total;
  final bool isCurrent;
  final String? cancelledReason;

  factory QuoteHistoryRow.fromJson(Map<String, dynamic> j) => QuoteHistoryRow(
        quoteId: j['quote_id'] as String? ?? '',
        versionId: j['version_id'] as String? ?? '',
        offerNumber: j['offer_number'] as String? ?? '',
        roomName: (j['room_name'] as String? ?? '').trim(),
        versionNo: asInt(j['version_no'], 1),
        status: j['status'] as String? ?? '',
        issuedAt: DateTime.tryParse(j['issued_at']?.toString() ?? ''),
        validUntil: j['valid_until']?.toString(),
        total: asDouble(j['total'], 0),
        isCurrent: j['is_current'] == true,
        cancelledReason: (j['cancelled_reason'] as String?)?.trim(),
      );

  bool get isAccepted => status == 'accepted';

  bool get isExpired {
    if (status == 'expired') return true;
    final d = DateTime.tryParse(validUntil ?? '');
    if (d == null) return false;
    return DateTime.now().isAfter(DateTime(d.year, d.month, d.day, 23, 59));
  }

  bool get isClosed =>
      status == 'superseded' ||
      status == 'rejected' ||
      status == 'cancelled' ||
      isExpired;

  /// الحالة اللي العميل بيشوفها. العرض المعتمد بيفضل معتمد حتى لو التاريخ عدّى.
  String get statusAr {
    if (isAccepted) return 'معتمد';
    if (status == 'rejected') return 'مرفوض';
    if (status == 'superseded' || status == 'cancelled') return 'اتقفل';
    if (isExpired) return 'انتهى';
    return 'جديد';
  }

  QuoteChipTone get statusTone {
    if (isAccepted) return QuoteChipTone.approved;
    if (status == 'rejected') return QuoteChipTone.warn;
    if (isClosed) return QuoteChipTone.muted;
    return QuoteChipTone.ok;
  }
}

/// كل عروض طلب واحد. مقصورة على `request_id` بتاع الطلب، مفيش حاجة بتتقرا
/// من طلب تاني.
final quoteHistoryProvider = FutureProvider.autoDispose.family<List<QuoteHistoryRow>, String>((ref, requestId) async {
  final rows =
      await ref.watch(quoteRepositoryProvider).fetchQuoteHistory(requestId);
  return [
    for (final r in rows) QuoteHistoryRow.fromJson(r),
  ];
});

/// عروض الطلب: صف واحد لكل عرض (`quote_id`) — النسخة الحالية لو موجودة،
/// وإلا أحدث نسخة. `get_quote_history` بيرجّع كل النسخ، فمن غير الفلتر ده
/// الطلب اللي اتعمل له تعديل بيبان كأنه عروض كتير.
List<QuoteHistoryRow> offersOf(List<QuoteHistoryRow> rows) {
  final byQuote = <String, QuoteHistoryRow>{};
  for (final row in rows) {
    final key = row.quoteId.isEmpty ? row.versionId : row.quoteId;
    final current = byQuote[key];
    if (current == null) {
      byQuote[key] = row;
      continue;
    }
    if (row.isCurrent && !current.isCurrent) {
      byQuote[key] = row;
    } else if (row.isCurrent == current.isCurrent &&
        (row.issuedAt?.isAfter(current.issuedAt ?? DateTime(0)) ?? false)) {
      byQuote[key] = row;
    }
  }
  return byQuote.values.toList();
}
