// دفعات الطلب — الحالة الحية لكل دفعة.
//
// الدفعات مش أرقام في العرض: لما الطلب يوصل التصنيع بتظهر دفعة التصنيع،
// ولما يبقى جاهز للتسليم بتظهر دفعة التسليم. الاستحقاق نفسه جاي من الداتابيز
// (`due_now`)، والشاشة بتعرض وبتنفّذ بس.
import 'package:flutter/material.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../widgets/feedback.dart';
import '../../../data/journey_repository.dart';
import '../quote_doc/quote_document.dart';
import 'payment_data.dart';
import 'payment_record_tile.dart';
import 'workshop_visit_dialog.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/dashed_border.dart';
import '../../../widgets/paid_progress_bar.dart';
import '../../../core/json_num.dart';

class PaymentDueScreen extends ConsumerWidget {
  const PaymentDueScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderPaymentsProvider(requestId));
    final journeyAsync = ref.watch(orderJourneyProvider(requestId));
    final refunds =
        ref.watch(requestRefundsProvider(requestId)).valueOrNull ??
        const <OrderRefundRow>[];
    final proofs =
        ref.watch(paymentProofsProvider(requestId)).valueOrNull ??
        const <String, List<PaymentProofRow>>{};
    final orderNumber =
        ref.watch(orderNumberProvider(requestId)).valueOrNull ?? '';
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: orderNumber.isEmpty ? 48 : 64,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('الدفعات'),
            if (orderNumber.isNotEmpty)
              Text(
                orderNumber,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.muted),
              ),
          ],
        ),
        centerTitle: true,
      ),
      body: AppRefresh(
        onRefresh: () =>
            refreshAll(ref, <ProviderOrFamily>[myDuePaymentsProvider]),
        child: async.when(
          loading: () => const AppLoadingBar(),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل الدفعات',
            onRetry: () => ref.invalidate(orderPaymentsProvider(requestId)),
          ),
          data: (rows) => _body(
            context,
            ref,
            rows,
            refunds,
            proofs,
            Map<String, dynamic>.from(
              (journeyAsync.valueOrNull?['cost'] as Map?) ?? const {},
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    List<OrderPaymentRow> rows,
    List<OrderRefundRow> refunds,
    Map<String, List<PaymentProofRow>> proofs,
    Map<String, dynamic> cost,
  ) {
    final due = rows.where((r) => r.dueNow).toList();
    final next = due.isEmpty ? null : due.first;
    final upcoming = <OrderPaymentRow>[
      for (final r in rows)
        if (r.id != next?.id && r.state != 'paid') r,
    ];
    // المدفوع بيتعرض مع إثباته ورقمه — قبل كده كان بيختفي من الشاشة خالص
    // بعد ما الورشة تأكده، فالعميل ماكانش شايف لا الصورة ولا الرقم.
    final recorded = <OrderPaymentRow>[
      for (final r in rows)
        if (r.state == 'paid') r,
    ];
    num egpOf(String key) => (asNum(cost[key]) ?? 0);
    final total = egpOf('total_egp');
    final paid = egpOf('paid_egp');
    final remaining = egpOf('remaining_egp');
    final paidPct = total <= 0 ? 0 : ((paid / total) * 100).round();

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 28),
      children: [
        // كارت المتبقي: المتبقي، مسار التقدم، وبعده مدفوع / إجمالي الطلب.
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'المتبقي',
                textAlign: TextAlign.start,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                formatEgp(remaining),
                textAlign: TextAlign.start,
                style: AppText.of(
                  context,
                ).pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s10),
              PaidProgressBar(paidPct: paidPct),
              const Divider(height: 1, color: AppColors.hairline),
              const SizedBox(height: AppSpace.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MoneyCell(
                      label: 'مدفوع',
                      value: formatEgp(paid),
                      align: CrossAxisAlignment.start,
                    ),
                  ),
                  Expanded(
                    child: _MoneyCell(
                      label: 'إجمالي الطلب',
                      value: formatEgp(total),
                      align: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: AppSpace.s14),
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.warmBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مستحقة عليك دلوقتي',
                  textAlign: TextAlign.start,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.warm),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  next.titleAr,
                  textAlign: TextAlign.start,
                  style: AppText.of(
                    context,
                  ).pageTitle.copyWith(color: AppColors.heading),
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  '${next.subtitleAr} · ${quotePercentAr(next.percent)} من إجمالي العرض',
                  textAlign: TextAlign.start,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.muted),
                ),
                if ((next.rejectReason ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    next.rejectReason!.trim(),
                    textAlign: TextAlign.start,
                    style: AppText.of(
                      context,
                    ).caption.copyWith(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: AppSpace.s12),
                const Divider(height: 1, color: AppColors.warmBorder),
                const SizedBox(height: AppSpace.s10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'المطلوب',
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.muted),
                    ),
                    const Spacer(),
                    Text(
                      formatEgp(next.amountEgp),
                      style: AppText.of(
                        context,
                      ).pageTitle.copyWith(color: AppColors.heading),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s10),
                _PrimaryAction(
                  label: next.state == 'rejected'
                      ? 'ارفع إثبات تاني'
                      : 'ارفع إثبات الدفع',
                  icon: Icons.file_upload_outlined,
                  onTap: () =>
                      context.push('/pay/$requestId/proof?payment=${next.id}'),
                ),
                if ((proofs[next.id] ?? const <PaymentProofRow>[])
                    .isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s8),
                  _ProofLine(proof: proofs[next.id]!.first),
                ],
                if (next.kind == 'deposit') ...[
                  const SizedBox(height: AppSpace.s2),
                  Center(
                    child: TextButton(
                      onPressed: () => showWorkshopVisitDialog(context),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'أو ادفع كاش في الورشة',
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.muted),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          Row(
            children: [
              Text(
                'باقي الدفعات',
                style: AppText.of(
                  context,
                ).cardTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(width: AppSpace.s10),
              const Expanded(
                child: Divider(color: AppColors.hairline, height: 1),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          for (var i = 0; i < upcoming.length; i++)
            if ((proofs[upcoming[i].id] ?? const <PaymentProofRow>[])
                .isNotEmpty)
              PaymentRecordTile(
                row: upcoming[i],
                proofs: proofs[upcoming[i].id]!,
                onUpload: () => context.push(
                  '/pay/$requestId/proof?payment=${upcoming[i].id}',
                ),
              )
            else
              _UpcomingRow(row: upcoming[i], last: i == upcoming.length - 1),
        ],
        if (recorded.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          Row(
            children: [
              Text(
                'مدفوعات مسجلة',
                style: AppText.of(
                  context,
                ).cardTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(width: AppSpace.s10),
              const Expanded(
                child: Divider(color: AppColors.hairline, height: 1),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          for (final row in recorded)
            PaymentRecordTile(
              row: row,
              proofs: proofs[row.id] ?? const <PaymentProofRow>[],
              showUploadAction: false,
            ),
        ],
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text(
              'لسه مفيش دفعات على الطلب ده.',
              textAlign: TextAlign.center,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.quieterText),
            ),
          ),
        if (refunds.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          Text(
            'استردادات',
            style: AppText.of(
              context,
            ).caption.copyWith(color: AppColors.quietText),
          ),
          const SizedBox(height: AppSpace.s8),
          for (final refund in refunds) ...[
            _RefundTile(refund: refund),
            const SizedBox(height: AppSpace.s10),
          ],
        ],
      ],
    );
  }
}

/// خلية مبلغ: عنوان صغير فوق ومبلغ تحته.
class _MoneyCell extends StatelessWidget {
  const _MoneyCell({
    required this.label,
    required this.value,
    required this.align,
  });

  final String label;
  final String value;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: text.caption.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpace.s2),
        Text(value, style: text.cardTitle.copyWith(color: AppColors.heading)),
      ],
    );
  }
}

/// دفعة جاية: خط تايم لاين على اليمين، ودايرة متقطّعة على حرفه (لسه مجاتش).
class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.row, required this.last});

  final OrderPaymentRow row;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // الخط الرأسي اللي بيوصل الدواير ببعضها.
          Container(
            width: 2,
            color: last ? Colors.transparent : AppColors.hairline,
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.sheetBorder),
              ),
              child: Row(
                children: [
                  const _DashedCircle(),
                  const SizedBox(width: AppSpace.s10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.titleAr,
                          style: text.cardTitle.copyWith(
                            color: AppColors.heading,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s3),
                        Text(
                          '${row.subtitleAr} · ${quotePercentAr(row.percent)}',
                          style: text.caption.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Text(
                    formatEgp(row.amountEgp),
                    style: text.cardTitle.copyWith(color: AppColors.heading),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// دايرة متقطّعة: الدفعة لسه مجاتش.
class _DashedCircle extends StatelessWidget {
  const _DashedCircle();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(22, 22),
      painter: const DashedBorderPainter(
        color: AppColors.oak400,
        radius: 11,
        strokeWidth: 1.4,
        dash: 3,
        gap: 3,
      ),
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
                  style: AppText.of(
                    context,
                  ).body.copyWith(color: AppColors.heading),
                ),
              ),
              Text(
                formatEgp(refund.amountEgp),
                style: AppText.of(
                  context,
                ).cardTitle.copyWith(color: AppColors.deepSuccess),
              ),
            ],
          ),
          if (refund.reason.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              refund.reason,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.quietText),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppText.of(
                    context,
                  ).body.copyWith(color: AppColors.onDarkSoft),
                ),
                if (icon != null) ...[
                  const SizedBox(width: AppSpace.s8),
                  Icon(icon, size: 18, color: AppColors.onDarkSoft),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// سطر الإثبات اللي تحت الدفعة المستحقة: الحالة، والرقم المرجعي اللي
/// العميل كتبه، وزرار يفتح صورة التحويل.
class _ProofLine extends ConsumerWidget {
  const _ProofLine({required this.proof});

  final PaymentProofRow proof;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppText.of(context);
    final rejected = proof.state == 'rejected';
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  proof.hasReference
                      ? 'إثبات مرفوع · رقم العملية ${proof.reference}'
                      : 'إثبات مرفوع · مفيش رقم متسجل',
                  style: text.caption.copyWith(color: AppColors.heading),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            proof.stateAr,
            style: text.caption.copyWith(
              color: rejected ? AppColors.danger : AppColors.warm,
            ),
          ),
          if (proof.hasImage) ...[
            const SizedBox(height: AppSpace.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => openPaymentProof(context, ref, proof),
                icon: const Icon(Icons.image_outlined, size: 16),
                label: Text(
                  'شوف صورة الإثبات',
                  style: text.caption.copyWith(color: AppColors.primary),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
