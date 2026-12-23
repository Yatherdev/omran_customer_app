// دفعات الطلب — الحالة الحية لكل دفعة.
//
// الدفعات مش أرقام في العرض: لما الطلب يوصل التصنيع بتظهر دفعة التصنيع،
// ولما يبقى جاهز للتسليم بتظهر دفعة التسليم. الاستحقاق نفسه جاي من الداتابيز
// (`due_now`)، والشاشة بتعرض وبتنفّذ بس.
import 'package:flutter/material.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import '../../../widgets/app_loading_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../widgets/feedback.dart';
import '../../../data/journey_repository.dart';
import '../journey/journey_shared.dart';
import '../journey/production_data.dart';
import 'payment_data.dart';
import 'payment_record_tile.dart';
import 'workshop_visit_dialog.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_refresh.dart';
import '../../../core/json_num.dart';

/// مقاسات صفحة الدفعات.
const double _kSummaryRingSize = 168;
const num _kPercentScale = 100;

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
    // نفس صورة الطلب اللي في صفحة التنفيذ: الهيرو مش فراغ ولا صورة عشوائية.
    final stagesData = ref.watch(orderStagesProvider(requestId)).valueOrNull;
    final stageList = stagesData == null
        ? const <ProductionStage>[]
        : buildStages(stagesData);
    final currentStage = currentStageOf(stageList);
    final heroUrls = currentStage == null
        ? const <String>[]
        : ref
                  .watch(stagePhotoUrlsProvider((requestId, currentStage.key)))
                  .valueOrNull ??
              const <String>[];
    final heroImage = heroUrls.isEmpty
        ? null
        : ref.watch(stageImageBuilderProvider)(heroUrls.first);
    return Scaffold(
      backgroundColor: AppColors.canvasTop,
      // نفس هيدر صفحات الطلب: العنوان على اليمين والكود في شيب على الشمال.
      appBar: JourneyAppBar(
        title: 'الحالة المالية والدفعات',
        reference: orderNumber.isEmpty ? null : orderNumber,
        background: AppColors.canvasTop,
      ),
      body: WarmBackdrop(
        child: AppRefresh(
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
              heroImage,
              orderNumber,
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
    Map<String, dynamic> costMap,
    Widget? heroImage,
    String orderNumber,
  ) {
    final sections = _PaymentSections.from(rows);
    final cost = _CostBreakdown.from(costMap);
    void uploadFor(OrderPaymentRow row) =>
        context.push('/pay/$requestId/proof?payment=${row.id}');

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s16,
        AppSpace.s16,
        28,
      ),
      children: [
        _MoneySummaryCard(cost: cost),
        if (sections.dueNow != null || sections.upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _UpcomingCard(
            dueNow: sections.dueNow,
            upcoming: sections.upcoming,
            proofs: proofs,
            onUpload: uploadFor,
          ),
        ],
        if (sections.recorded.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _RecordedCard(recorded: sections.recorded, proofs: proofs),
        ],
        if (rows.isEmpty) const _NoPaymentsNote(),
        const SizedBox(height: AppSpace.s16),
        const _ProtectedPaymentsLine(),
        if (refunds.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          _RefundsSection(refunds: refunds),
        ],
      ],
    );
  }
}

/// تقسيم الدفعات: المستحق دلوقتي، القادمة، والمسجّلة — منطق بس، من غير رسم.
class _PaymentSections {
  const _PaymentSections({
    required this.dueNow,
    required this.upcoming,
    required this.recorded,
  });

  factory _PaymentSections.from(List<OrderPaymentRow> rows) {
    final dueNow = rows.where((row) => row.dueNow).firstOrNull;
    return _PaymentSections(
      dueNow: dueNow,
      upcoming: [
        for (final row in rows)
          if (row.id != dueNow?.id && row.state != 'paid') row,
      ],
      // المدفوع بيتعرض مع إثباته ورقمه — مش بيختفي بعد ما الورشة تأكده.
      recorded: [
        for (final row in rows)
          if (row.state == 'paid') row,
      ],
    );
  }

  final OrderPaymentRow? dueNow;
  final List<OrderPaymentRow> upcoming;
  final List<OrderPaymentRow> recorded;
}

/// أرقام الكارت العلوي: الإجمالي، المدفوع، المتبقي، والنسبة.
class _CostBreakdown {
  const _CostBreakdown({
    required this.total,
    required this.paid,
    required this.remaining,
  });

  factory _CostBreakdown.from(Map<String, dynamic> cost) {
    num read(String key) => asNum(cost[key]) ?? 0;
    return _CostBreakdown(
      total: read('total_egp'),
      paid: read('paid_egp'),
      remaining: read('remaining_egp'),
    );
  }

  final num total;
  final num paid;
  final num remaining;

  bool get hasTotal => total > 0;
  double get paidRatio => hasTotal ? paid / total : 0;
  int get paidPercent =>
      hasTotal ? ((paid / total) * _kPercentScale).round() : 0;
}

/// كارت واحد: دايرة النسبة، المتبقي، وعمودين مدفوع/إجمالي.
class _MoneySummaryCard extends StatelessWidget {
  const _MoneySummaryCard({required this.cost});

  final _CostBreakdown cost;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cost.hasTotal)
            Center(
              child: DayRing(
                value: cost.paidRatio,
                center: '٪${formatCountAr(cost.paidPercent)}',
                footer: 'مدفوع',
                size: _kSummaryRingSize,
              ),
            ),
          const SizedBox(height: AppSpace.s12),
          Text(
            'المتبقي',
            textAlign: TextAlign.center,
            style: text.label.copyWith(color: AppColors.faint),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatEgp(cost.remaining),
              textAlign: TextAlign.center,
              style: text.numeral.copyWith(color: AppColors.heading),
            ),
          ),
          if (cost.hasTotal) ...[
            const SizedBox(height: AppSpace.s14),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: AppSpace.s12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MoneyColumn(label: 'المدفوع', value: formatEgp(cost.paid)),
                  const VerticalDivider(
                    width: AppSpace.s16,
                    thickness: 1,
                    color: AppColors.hairline,
                  ),
                  _MoneyColumn(
                    label: 'إجمالي الطلب',
                    value: formatEgp(cost.total),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «الدفعات القادمة»: المستحقة الأولى، وبعدها الباقي.
class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({
    required this.dueNow,
    required this.upcoming,
    required this.proofs,
    required this.onUpload,
  });

  final OrderPaymentRow? dueNow;
  final List<OrderPaymentRow> upcoming;
  final Map<String, List<PaymentProofRow>> proofs;
  final ValueChanged<OrderPaymentRow> onUpload;

  @override
  Widget build(BuildContext context) {
    final due = dueNow;
    return _RowsCard(
      title: 'الدفعات القادمة',
      children: [
        if (due != null)
          _DueRow(
            row: due,
            proofs: proofs[due.id] ?? const <PaymentProofRow>[],
            onUpload: () => onUpload(due),
          ),
        for (final row in upcoming)
          (proofs[row.id] ?? const <PaymentProofRow>[]).isNotEmpty
              ? PaymentRecordTile(
                  row: row,
                  proofs: proofs[row.id]!,
                  onUpload: () => onUpload(row),
                  mark: const _StatusMark(done: false),
                )
              : _UpcomingRow(row: row, mark: const _StatusMark(done: false)),
      ],
    );
  }
}

/// «الدفعات المسجلة»: كل دفعة مدفوعة بإثباتها.
class _RecordedCard extends StatelessWidget {
  const _RecordedCard({required this.recorded, required this.proofs});

  final List<OrderPaymentRow> recorded;
  final Map<String, List<PaymentProofRow>> proofs;

  @override
  Widget build(BuildContext context) {
    return _RowsCard(
      title: 'الدفعات المسجلة',
      children: [
        for (final row in recorded)
          PaymentRecordTile(
            row: row,
            proofs: proofs[row.id] ?? const <PaymentProofRow>[],
            showUploadAction: false,
            mark: const _StatusMark(done: true),
          ),
      ],
    );
  }
}

/// سطر «لسه مفيش دفعات على الطلب ده».
class _NoPaymentsNote extends StatelessWidget {
  const _NoPaymentsNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s20),
      child: Text(
        'لسه مفيش دفعات على الطلب ده.',
        textAlign: TextAlign.center,
        style: AppText.of(
          context,
        ).caption.copyWith(color: AppColors.quieterText),
      ),
    );
  }
}

/// سطر الدرع تحت الدفعات.
class _ProtectedPaymentsLine extends StatelessWidget {
  const _ProtectedPaymentsLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.verified_user_outlined,
          size: 15,
          color: AppColors.faint,
        ),
        const SizedBox(width: AppSpace.s6),
        Text(
          'المدفوعات موثقة ومحمية بالكامل',
          style: AppText.of(context).label.copyWith(color: AppColors.faint),
        ),
      ],
    );
  }
}

/// قسم الاستردادات.
class _RefundsSection extends StatelessWidget {
  const _RefundsSection({required this.refunds});

  final List<OrderRefundRow> refunds;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
    );
  }
}

/// كارت الصفوف: حدود واحدة وخطوط رفيعة بين السطور، بدل كارت لكل صف.
class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.children, this.title});
  final List<Widget> children;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsetsDirectional.fromSTEB(
        0,
        AppSpace.s16,
        0,
        AppSpace.s10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.s16,
                0,
                AppSpace.s16,
                AppSpace.s6,
              ),
              child: Text(
                title!,
                style: AppText.of(
                  context,
                ).pageTitle.copyWith(color: AppColors.heading),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

/// دفعة جاية: صف بسيط — الاسم، النسبة، والمبلغ.
class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.row, required this.mark});

  final OrderPaymentRow row;
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s12,
        AppSpace.s16,
        AppSpace.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.titleAr,
                  style: text.cardTitle.copyWith(color: AppColors.heading),
                ),
                const SizedBox(height: AppSpace.s3),
                Text(
                  row.subtitleAr,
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
          const SizedBox(width: AppSpace.s8),
          mark,
        ],
      ),
    );
  }
}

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
                      : 'إثبات مرفوع · الرقم لسه ما اتسجّلش',
                  style: text.caption.copyWith(color: AppColors.heading),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            proof.stateAr,
            style: text.caption.copyWith(
              color: rejected ? AppColors.danger : AppColors.primary,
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

/// عمود في كارت الفلوس: ليبيل باهت وقيمة تحته.
class _MoneyColumn extends StatelessWidget {
  const _MoneyColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.caption.copyWith(color: AppColors.faint),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: text.body.copyWith(
                color: AppColors.heading,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// علامة حالة الدفعة: صح أخضر للمسددة، ودايرة فاضية للمستحقة.
class _StatusMark extends StatelessWidget {
  const _StatusMark({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.successTint : Colors.transparent,
        border: done ? null : Border.all(color: AppColors.hairline, width: 1.6),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.success)
          : null,
    );
  }
}

/// الدفعة المستحقة: أول عنصر في «الدفعات القادمة»، بحدود عنبرية خفيفة
/// وخلفية دافية وعلامة حالة عنبرية — مش كارت منفصل بلغة تانية.
class _DueRow extends StatelessWidget {
  const _DueRow({
    required this.row,
    required this.proofs,
    required this.onUpload,
  });

  final OrderPaymentRow row;
  final List<PaymentProofRow> proofs;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final rejected = row.state == 'rejected';
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s12,
        AppSpace.s16,
        AppSpace.s12,
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.titleAr,
                      style: text.cardTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      rejected
                          ? (row.rejectReason ?? '').trim().isEmpty
                                ? 'الإثبات اترفض — ارفع واحد تاني'
                                : 'مرفوضة: ${row.rejectReason!.trim()}'
                          : row.subtitleAr,
                      style: text.caption.copyWith(
                        color: rejected ? AppColors.danger : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Text(
                formatEgp(row.amountEgp),
                style: text.cardTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(width: AppSpace.s8),
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  size: 13,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
          if (proofs.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s6),
            _ProofLine(proof: proofs.first),
          ],
          const SizedBox(height: AppSpace.s10),
          SizedBox(
            height: 40,
            child: AmberGradientButton(
              label: rejected
                  ? 'ارفع إثبات تاني'
                  : proofs.isEmpty
                  ? 'ارفع إثبات الدفع'
                  : 'إثبات مرفوع — ارفع غيره',
              onPressed: onUpload,
              height: 40,
              showIcon: false,
            ),
          ),
          if (row.kind == 'deposit') ...[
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
                  ).caption.copyWith(color: AppColors.body),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
