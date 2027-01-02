part of 'payment_due_screen.dart';

/// دفعة جاية: صف بسيط — الاسم، النسبة، والمبلغ.
class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.row, required this.mark});

  final OrderPaymentRow row;
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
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
                  paymentKindTitleFor(row.kind, isArabic: f.isArabic),
                  style: text.cardTitle.copyWith(color: AppColors.heading),
                ),
                const SizedBox(height: AppSpace.s3),
                Text(
                  paymentKindStageFor(row.kind, isArabic: f.isArabic),
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Text(
            f.egp(row.amountEgp),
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
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.stat),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context)
            .refundRow(refund.paymentTitleAr),
                  style: AppText.of(
                    context,
                  ).body.copyWith(color: AppColors.heading),
                ),
              ),
              Text(
                f.egp(refund.amountEgp),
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
        borderRadius: BorderRadius.circular(AppRadius.banner),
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
                      ? AppLocalizations.of(context)
                .proofUploadedRef(proof.reference)
                      : AppLocalizations.of(context).proofUploadedNoRef,
                  style: text.caption.copyWith(color: AppColors.heading),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            proofStateLabel(AppLocalizations.of(context), proof.state),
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
                icon: const Icon(Icons.image_outlined, size: AppIconSize.md),
                label: Text(
                  AppLocalizations.of(context).seeProofImage,
                  style: text.caption.copyWith(color: AppColors.primary),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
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
              style: text.cardTitle.copyWith(color: AppColors.heading),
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
          ? const Icon(Icons.check_rounded, size: AppIconSize.sm, color: AppColors.success)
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
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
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
        borderRadius: BorderRadius.circular(AppRadius.card),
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
                      paymentKindTitleFor(row.kind, isArabic: f.isArabic),
                      style: text.cardTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      rejected
                          ? (row.rejectReason ?? '').trim().isEmpty
                                ? AppLocalizations.of(context).proofRejectedUploadAgain
                                : AppLocalizations.of(context)
                      .rejectedReason(row.rejectReason!.trim())
                          : paymentKindStageFor(row.kind,
                              isArabic: f.isArabic),
                      style: text.caption.copyWith(
                        color: rejected ? AppColors.danger : AppColors.muted,
                      ),
                    ),
                    if (row.isPartlyPaid) ...[
                      const SizedBox(height: AppSpace.s3),
                      Text(
                        AppLocalizations.of(context).paymentRemaining(
                          localizedRoomNameFromArabic(
                            AppLocalizations.of(context),
                            row.titleAr,
                            isArabic:
                                AppLocalizations.of(context).localeName != 'en',
                          ),
                          f.egp(row.remainingEgp),
                        ),
                        style: text.caption.copyWith(color: AppColors.heading),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Text(
                f.egp(row.amountEgp),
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
            // ٤٤ على الأقل: زرار رفع الإثبات كان ٤٠ وده أصغر من حد اللمس.
            height: 44,
            child: AmberGradientButton(
              label: rejected
                  ? AppLocalizations.of(context).uploadAnotherProof
                  : proofs.isEmpty
                  ? AppLocalizations.of(context).uploadPaymentProof
                  : AppLocalizations.of(context).proofUploadedChangeIt,
              onPressed: onUpload,
              height: 44,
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
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  AppLocalizations.of(context).orPayCashWorkshop,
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
