// دفعات الطلب — الحالة الحية لكل دفعة.
//
// الدفعات مش أرقام في العرض: لما الطلب يوصل التصنيع بتظهر دفعة التصنيع،
// ولما يبقى جاهز للتسليم بتظهر دفعة التسليم. الاستحقاق نفسه جاي من الداتابيز
// (`due_now`)، والشاشة بتعرض وبتنفّذ بس.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../data/journey_repository.dart';
import '../quote_doc/quote_document.dart';
import 'payment_data.dart';
import '../../../core/theme/theme.dart';

class PaymentDueScreen extends ConsumerWidget {
  const PaymentDueScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderPaymentsProvider(requestId));
    final journeyAsync = ref.watch(orderJourneyProvider(requestId));
    final refunds = ref.watch(requestRefundsProvider(requestId)).valueOrNull ??
        const <OrderRefundRow>[];
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: Text(
          'الدفعات',
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: context.sizes.f(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
        ),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(orderPaymentsProvider(requestId)),
            child: const Text('حصلت مشكلة، جرّب تاني'),
          ),
        ),
        data: (rows) => _body(
            context,
            ref,
            rows,
            refunds,
            Map<String, dynamic>.from(
                (journeyAsync.valueOrNull?['cost'] as Map?) ?? const {}),
          ),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, List<OrderPaymentRow> rows,
      List<OrderRefundRow> refunds, Map<String, dynamic> cost) {
    final due = rows.where((r) => r.dueNow).toList();
    final next = due.isEmpty ? null : due.first;
    num egpOf(String key) => (cost[key] as num?) ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        // إجمالي / مدفوع / متبقي من نفس snapshot بتاع get_order_journey.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              _Total(label: 'الإجمالي', value: egpOf('total_egp')),
              _Total(label: 'المدفوع', value: egpOf('paid_egp')),
              _Total(label: 'المتبقي', value: egpOf('remaining_egp')),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (next != null) ...[
          Text(
            'مستحقة عليك دلوقتي',
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: context.sizes.f(10.5),
              fontWeight: FontWeight.w700,
              color: AppColors.labelSection,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            next.titleAr,
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: context.sizes.f(23),
              fontWeight: FontWeight.w700,
              color: AppColors.heading,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${next.subtitleAr} · ${quotePercentAr(next.percent)} من إجمالي العرض',
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: context.sizes.f(11.5),
              height: 1.7,
              color: AppColors.quietText,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.sheetBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'المطلوب',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(10),
                    color: AppColors.quietText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatEgp(next.amountEgp),
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(27),
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                _PrimaryAction(
                  label: 'ارفع إثبات الدفع',
                  onTap: () => context.push(
                    '/pay/$requestId/proof?payment=${next.id}',
                  ),
                ),
                // الزيارة شغالة على الدفعة الأولى بس (شاشة الزيارة بتحجز
                // ميعاد للعميل وبتأكد المقدم)، فمابنعرضهاش لدفعة التصنيع
                // أو التسليم.
                if (next.kind == 'deposit') ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => context.push('/visit/$requestId'),
                    child: const Text('أو ادفع كاش في الورشة'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          'كل الدفعات',
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: context.sizes.f(10.5),
            fontWeight: FontWeight.w700,
            color: AppColors.quietText,
          ),
        ),
        const SizedBox(height: 8),
        for (final row in rows) ...[
          _PaymentTile(
            row: row,
            onUpload: row.state == 'due' || row.state == 'rejected'
                ? () => context.push(
                      '/pay/$requestId/proof?payment=${row.id}',
                    )
                : null,
          ),
          const SizedBox(height: 10),
        ],
        if (rows.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text(
              'لسه مفيش دفعات على الطلب ده.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: context.sizes.f(11.5),
                color: AppColors.quieterText,
              ),
            ),
          ),
        if (refunds.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'استردادات',
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: context.sizes.f(10.5),
              fontWeight: FontWeight.w700,
              color: AppColors.quietText,
            ),
          ),
          const SizedBox(height: 8),
          for (final refund in refunds) ...[
            _RefundTile(refund: refund),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

/// استرداد على دفعة: المبلغ والسبب. العميل بيشوفه مع الدفعات.
class _RefundTile extends StatelessWidget {
  const _RefundTile({required this.refund});

  final OrderRefundRow refund;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'استرداد · ${refund.paymentTitleAr}',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(14),
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading,
                  ),
                ),
              ),
              Text(
                formatEgp(refund.amountEgp),
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: context.sizes.f(15),
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepSuccess,
                ),
              ),
            ],
          ),
          if (refund.reason.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              refund.reason,
              style: TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: context.sizes.f(11),
                height: 1.6,
                color: AppColors.quietText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value});

  final String label;
  final num value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: context.sizes.f(10),
              color: AppColors.quieterText,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            formatEgp(value.toDouble()),
            style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: context.sizes.f(13),
              fontWeight: FontWeight.w700,
              color: AppColors.heading,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: context.sizes.f(14),
                fontWeight: FontWeight.w700,
                color: AppColors.onDarkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.row, this.onUpload});

  final OrderPaymentRow row;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (row.state) {
      'paid' => (AppColors.successTint, AppColors.deepSuccess),
      'rejected' => (AppColors.errorTint, AppColors.deepError),
      'under_review' => (AppColors.warningTint, AppColors.warning),
      _ => (AppColors.cardTop, AppColors.quietText),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.titleAr,
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${row.subtitleAr} · ${quotePercentAr(row.percent)}',
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(10),
                        color: AppColors.quieterText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  row.stateAr,
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(9.5),
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                formatEgp(row.amountEgp),
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: context.sizes.f(15),
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              if (onUpload != null)
                TextButton(
                  onPressed: onUpload,
                  child: Text(
                    row.state == 'rejected' ? 'ارفع تاني' : 'ارفع الإثبات',
                  ),
                ),
            ],
          ),
          if (row.state == 'rejected' &&
              (row.rejectReason ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.errorTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'الورشة رفضت الإثبات: ${row.rejectReason}',
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: context.sizes.f(10.5),
                  height: 1.6,
                  color: AppColors.deepError,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
