part of 'payment_due_screen.dart';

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
                center: AppFormats.of(
                  AppLocalizations.of(context).localeName,
                ).isArabic
                    ? '٪${formatCountAr(cost.paidPercent)}'
                    : '${AppFormats.of(AppLocalizations.of(context).localeName).digits(cost.paidPercent)}%',
                footer: AppLocalizations.of(context).paidLabel,
                size: _kSummaryRingSize,
              ),
            ),
          const SizedBox(height: AppSpace.s12),
          Text(
            AppLocalizations.of(context).remainingLabel,
            textAlign: TextAlign.center,
            style: text.caption.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppFormats.of(AppLocalizations.of(context).localeName)
                  .egp(cost.remaining),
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
                  _MoneyColumn(
                    label: AppLocalizations.of(context).paidTotalLabel,
                    value: AppFormats.of(
                      AppLocalizations.of(context).localeName,
                    ).egp(cost.paid),
                  ),
                  const VerticalDivider(
                    width: AppSpace.s16,
                    thickness: 1,
                    color: AppColors.hairline,
                  ),
                  _MoneyColumn(
                    label: AppLocalizations.of(context).orderTotalLabel,
                    value: AppFormats.of(
                      AppLocalizations.of(context).localeName,
                    ).egp(cost.total),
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
      title: AppLocalizations.of(context).upcomingPayments,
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
      title: AppLocalizations.of(context).recordedPayments,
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
        AppLocalizations.of(context).noPaymentsYet,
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
        // النص الإنجليزي أطول من العربي: بيلفّ جوه السطر بدل ما يخرج بره
        // الشاشة على موبايل ٣٢٠.
        Flexible(
          child: Text(
            AppLocalizations.of(context).paymentsProtected,
            textAlign: TextAlign.center,
            style: AppText.of(context).label.copyWith(color: AppColors.faint),
          ),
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
          AppLocalizations.of(context).refundsLabel,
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
                ).sectionTitle.copyWith(color: AppColors.heading),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

