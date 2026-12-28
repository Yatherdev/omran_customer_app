part of 'receipt_screen.dart';

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final ink = filled ? AppColors.onDarkSoft : AppColors.primary;
    return SizedBox(
      height: s.d(AppSize.glassButton),
      child: Material(
        color: filled ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: busy ? null : onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: filled ? null : Border.all(color: AppColors.sheetBorder),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (busy)
                    SizedBox(
                      width: s.d(16),
                      height: s.d(16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ink,
                      ),
                    )
                  else
                    Icon(icon, size: s.d(18), color: ink),
                  SizedBox(width: s.d(8)),
                  Text(
                    label,
                    style: AppText.of(context).body.copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptSheet extends StatelessWidget {
  const _ReceiptSheet({required this.receipt});

  final PaymentReceipt receipt;

  @override
  Widget build(BuildContext context) {
    // المعادلة لازم تقفل دايمًا: إجمالي الطلب − المدفوع = المتبقي.
    assert(
      (receipt.orderTotalEgp - receipt.orderPaidEgp - receipt.orderRemainingEgp)
              .abs() <
          0.01,
      'الإيصال مش متوازن: ${receipt.orderTotalEgp} - '
      '${receipt.orderPaidEgp} != ${receipt.orderRemainingEgp}',
    );
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    final date = AppFormats.of(
      AppLocalizations.of(context).localeName,
    ).date(receipt.paidAt ?? receipt.issuedAt);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: s.radius(AppRadius.glassSheet),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        s.d(16),
        s.d(16),
        s.d(16),
        s.d(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // الترويسة: العنوان يمين واللوجو شمال، وتحتها الخط الذهبي.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).receiptTitle,
                      style: text.title.copyWith(color: AppColors.heading),
                    ),
                    SizedBox(height: s.d(4)),
                    Text(
                      AppLocalizations.of(context).receiptSubtitle,
                      style: text.meta.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              SizedBox(width: s.d(10)),
              Image.asset(
                'assets/brand/omran-lockup-dark.png',
                height: s.d(AppSize.glassLogo),
              ),
            ],
          ),
          SizedBox(height: s.d(12)),
          Container(height: s.d(1.5), color: AppColors.glassGold),
          SizedBox(height: s.d(14)),
          // شبكة ٢×٢: رقم الإيصال والحالة يمين، رقم الطلب والتاريخ شمال.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Field(
                  label: AppLocalizations.of(context).receiptNumber,
                  value: receipt.receiptNo,
                  center: true,
                ),
              ),
              Expanded(
                child: _Field(
                  label: AppLocalizations.of(context).orderNumberLabel,
                  value: receipt.orderNumber,
                  center: true,
                ),
              ),
            ],
          ),
          SizedBox(height: s.d(12)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Field(
                  label: AppLocalizations.of(context).statusTextLabel,
                  value: AppLocalizations.of(context).paidStatus,
                  valueColor: AppColors.deepSuccess,
                  center: true,
                ),
              ),
              Expanded(
                child: _Field(label: AppLocalizations.of(context).dateLabel, value: date, center: true),
              ),
            ],
          ),
          SizedBox(height: s.d(14)),
          // بلوك المبلغ: المبلغ والتفقيط، والختم على الشمال.
          Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              s.d(14),
              s.d(14),
              s.d(14),
              s.d(12),
            ),
            decoration: BoxDecoration(
              color: AppColors.warmBg,
              borderRadius: s.radius(AppRadius.glassAmount),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Row(
              children: [
                const _PaidStamp(),
                SizedBox(width: s.d(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).amountPaid,
                        style: text.meta.copyWith(color: AppColors.warm),
                      ),
                      SizedBox(height: s.d(4)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          AppFormats.of(AppLocalizations.of(context).localeName).egp(receipt.amountEgp),
                          style: text.amount.copyWith(
                            color: AppColors.heading,
                            fontFamily: AppText.sans,
                          ),
                        ),
                      ),
                      SizedBox(height: s.d(4)),
                      Text(
                        AppFormats.of(
                                    AppLocalizations.of(context).localeName)
                                .isArabic
                            ? tafqitEgp(receipt.amountEgp)
                            : tafqitEgpEn(receipt.amountEgp),
                        style: text.meta.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: s.d(6)),
          _Kv(label: AppLocalizations.of(context).clientLabel, value: receipt.customerName),
          _Kv(label: AppLocalizations.of(context).paymentKindLabel, value: kindLabel(AppLocalizations.of(context), receipt.kind)),
          _Kv(label: AppLocalizations.of(context).paymentMethodLabel, value: methodLabel(AppLocalizations.of(context), receipt.method)),
          _Kv(label: AppLocalizations.of(context).orderTotalLabel, value: AppFormats.of(AppLocalizations.of(context).localeName).egp(receipt.orderTotalEgp)),
          _Kv(
            label: AppLocalizations.of(context).remainingAfterPayment,
            value: AppFormats.of(AppLocalizations.of(context).localeName).egp(receipt.orderRemainingEgp),
          ),
          SizedBox(height: s.d(12)),
          Text(
            AppLocalizations.of(context).receiptFooterNote,
            style: text.tiny.copyWith(color: AppColors.quieterText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// نوع الدفعة بلغة العميل، والمفتاح اللي جاي من الداتابيز زي ما هو.
  static String kindLabel(AppLocalizations l10n, String kind) => switch (kind) {
    'deposit' => l10n.receiptKindFirst,
    'making' => l10n.receiptKindMaking,
    'delivery' => l10n.receiptKindDelivery,
    'balance' => l10n.receiptKindFinal,
    _ => l10n.receiptKindGeneric,
  };

  /// طريقة الدفع بلغة العميل.
  static String methodLabel(AppLocalizations l10n, String? method) =>
      switch (method) {
        null || '' => l10n.notRecorded,
        'vodafone_cash' || 'vodafone' => l10n.payVodafoneCash,
        'instapay' => l10n.payInstapay,
        'cash' || 'cash_at_workshop' => l10n.cashMethod,
        'bank' || 'transfer' => l10n.bankTransfer,
        _ => method,
      };
}

/// خانة بعنوان صغير فوق وقيمة تحتها.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.center = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool center;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.end,
      children: [
        Text(label, style: text.meta.copyWith(color: AppColors.muted)),
        SizedBox(height: s.d(3)),
        Text(
          value,
          style: text.body.copyWith(color: valueColor ?? AppColors.heading),
          textAlign: center ? TextAlign.center : TextAlign.end,
        ),
      ],
    );
  }
}

/// ختم «مدفوعة» المائل على بلوك المبلغ.
class _PaidStamp extends StatelessWidget {
  const _PaidStamp();

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    return Transform.rotate(
      angle: -0.12,
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: s.d(10),
          vertical: s.d(8),
        ),
        decoration: BoxDecoration(
          borderRadius: s.radius(AppRadius.control),
          border: Border.all(color: AppColors.warm, width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context).paidStatus, style: text.tiny.copyWith(color: AppColors.warm)),
            SizedBox(height: s.d(2)),
            Text('OMRAN', style: text.tiny.copyWith(color: AppColors.warm)),
          ],
        ),
      ),
    );
  }
}

class _Kv extends StatelessWidget {
  const _Kv({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppPrint.of(context);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(vertical: s.d(11)),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.glassLineFaint)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.meta.copyWith(color: AppColors.glassFaint)),
          Flexible(
            child: Text(
              value.isEmpty ? '—' : value,
              style: text.body.copyWith(color: AppColors.glassInk),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

/// خط التقطيع المنقّط بين ترويسة الشركة وباقي الإيصال.
