// دفعات الطلب — الحالة الحية لكل دفعة.
//
// الدفعات مش أرقام في العرض: لما الطلب يوصل التصنيع بتظهر دفعة التصنيع،
// ولما يبقى جاهز للتسليم بتظهر دفعة التسليم. الاستحقاق نفسه جاي من الداتابيز
// (`due_now`)، والشاشة بتعرض وبتنفّذ بس.
import 'package:flutter/material.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../widgets/feedback.dart';
import '../../../data/journey_repository.dart';
import '../journey/production_data.dart';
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
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: orderNumber.isEmpty ? 48 : 64,
        backgroundColor: AppColors.canvasTop,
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
    Map<String, dynamic> cost,
    Widget? heroImage,
    String orderNumber,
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
        // الهيرو: صورة الطلب، والمتبقي بخط الواجهة الكبير.
        HeroCard(
          image: heroImage,
          label: 'دفعات الطلب',
          title: 'متبقي ${formatEgp(remaining)}',
          sub: total > 0
              ? 'مدفوع ${formatEgp(paid)} من ${formatEgp(total)}'
              : null,
          topTrailing: orderNumber.isEmpty
              ? null
              : OnImageBadge(text: orderNumber),
        ),
        if (total > 0) ...[
          const SizedBox(height: AppSpace.s12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const TintedIcon(
                      icon: Icons.account_balance_wallet_outlined,
                      color: AppColors.amberDeep,
                      tint: AppColors.amberTint,
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SheetLabel('حالة السداد'),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            '${formatEgp(paid)} من ${formatEgp(total)}',
                            style: AppText.of(
                              context,
                            ).bodyLarge.copyWith(color: AppColors.heading),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      text: '${formatCountAr(paidPct)}٪ مدفوع',
                      color: AppColors.amberDeep,
                      tint: AppColors.amberTint,
                      dot: false,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s14),
                PaidProgressBar(paidPct: paidPct, showLabel: false),
              ],
            ),
          ),
        ],
        if (next != null) ...[
          const SizedBox(height: AppSpace.s12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    TintedIcon(
                      icon: next.state == 'rejected'
                          ? Icons.error_outline_rounded
                          : Icons.payments_outlined,
                      color: next.state == 'rejected'
                          ? AppColors.danger
                          : AppColors.amberDeep,
                      tint: next.state == 'rejected'
                          ? AppColors.redTint
                          : AppColors.amberTint,
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مستحقة عليك دلوقتي',
                            textAlign: TextAlign.start,
                            style: AppText.of(
                              context,
                            ).caption.copyWith(color: AppColors.amberDeep),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            next.titleAr,
                            textAlign: TextAlign.start,
                            style: AppText.of(
                              context,
                            ).pageTitle.copyWith(color: AppColors.heading),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      text: next.state == 'rejected' ? 'مرفوضة' : 'مستحقة',
                      color: next.state == 'rejected'
                          ? AppColors.danger
                          : AppColors.amberDeep,
                      tint: next.state == 'rejected'
                          ? AppColors.redTint
                          : AppColors.amberTint,
                    ),
                  ],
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
                // «المطلوب» والمبلغ جنب بعض على اليمين: رقم واحد بيتقري في سطر
                // واحد، مش ليبيل في طرف ورقم في الطرف التاني.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatEgp(next.amountEgp),
                      style: AppText.of(context).numeral.copyWith(
                        fontSize: 26,
                        color: AppColors.heading,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Text(
                      'المطلوب',
                      style: AppText.of(
                        context,
                      ).label.copyWith(color: AppColors.faint),
                    ),
                    const Spacer(),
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
          const SizedBox(height: AppSpace.s12),
          _RowsCard(
            title: 'باقي الدفعات',
            children: [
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
                  _UpcomingRow(row: upcoming[i]),
            ],
          ),
        ],
        if (recorded.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _RowsCard(
            title: 'مدفوعات مسجلة',
            children: [
              for (final row in recorded)
                PaymentRecordTile(
                  row: row,
                  proofs: proofs[row.id] ?? const <PaymentProofRow>[],
                  showUploadAction: false,
                ),
            ],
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
  const _UpcomingRow({required this.row});

  final OrderPaymentRow row;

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
        children: [
          const _DashedCircle(),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.titleAr,
                  style: text.bodyLarge.copyWith(color: AppColors.body),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  '${row.subtitleAr} · ${quotePercentAr(row.percent)}',
                  style: text.label.copyWith(color: AppColors.faint),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Text(
            formatEgp(row.amountEgp),
            style: text.bodyLarge.copyWith(color: AppColors.heading),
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
