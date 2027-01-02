part of 'contract_sign_view.dart';

class _ContractHero extends StatelessWidget {
  const _ContractHero({
    required this.number,
    required this.signed,
    required this.workshopName,
    required this.customerName,
    this.issuedLabel,
    this.customerPhone,
  });

  final String number;
  final bool signed;
  final String workshopName;
  final String customerName;
  final String? issuedLabel;
  final String? customerPhone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.accentSoft],
        ),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // رقم العقد: المكان الوحيد اللي بيظهر فيه.
                    Text(
                      AppLocalizations.of(context).contractNumber(omranIsolate(number)),
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading),
                    ),
                    if (issuedLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s2),
                        child: Text(issuedLabel!,
                            style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              OmranStatusPill(
                label: signed ? AppLocalizations.of(context).signedState : AppLocalizations.of(context).readyToSign,
                tone: signed ? OmranPillTone.success : OmranPillTone.warm,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          _PartyRow(label: AppLocalizations.of(context).workshopParty, value: workshopName, side: AppLocalizations.of(context).firstParty),
          _PartyRow(
            label: AppLocalizations.of(context).customerParty,
            value: customerName,
            side: AppLocalizations.of(context).secondParty,
            meta: customerPhone == null ? null : omranPhone(customerPhone!),
            last: true,
          ),
        ],
      ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.label,
    required this.value,
    required this.side,
    this.meta,
    this.last = false,
  });

  final String label;
  final String value;
  final String side;
  final String? meta;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.dividerSoft)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppText.of(context)
                      .body.copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.heading),
                ),
                // الموبايل سطر تحت الاسم، مش ملزوق بنقطة في نص السطر.
                if (meta != null && meta!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s2),
                    child: Text(
                      omranIsolate(meta!),
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s6),
          Text(side, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// جدول ملخص الطلب: بند / كمية / مبلغ، وسطر الإجمالي مفصول بخط.
class _OrderTable extends StatelessWidget {
  const _OrderTable({required this.lines, required this.total});

  final List<OmranContractLine> lines;
  final String total;

  @override
  Widget build(BuildContext context) {
    final head = AppText.of(context).caption.copyWith(color: AppColors.muted);
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 5, child: Text(AppLocalizations.of(context).clauseLabel, style: head)),
            const SizedBox(width: AppSpace.s6),
            SizedBox(width: AppSize.contractColQty, child: Text(AppLocalizations.of(context).quantityLabel, style: head)),
            const SizedBox(width: AppSpace.s6),
            SizedBox(
              width: 92,
              child: Text(AppLocalizations.of(context).amountEgpLabel, style: head, textAlign: TextAlign.end),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        const Divider(height: 1, color: AppColors.hairline),
        for (final l in lines)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s9),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.dividerSoft)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    l.title,
                    style: AppText.of(context)
                        .body.copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.heading),
                  ),
                ),
                const SizedBox(width: AppSpace.s6),
                SizedBox(
                  width: 56,
                  child: Text(l.qty ?? '',
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                ),
                const SizedBox(width: AppSpace.s6),
                SizedBox(
                  width: 92,
                  child: Text(
                    l.amount ?? '',
                    textAlign: TextAlign.end,
                    style: AppText.of(context)
                        .body.copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.heading),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.s4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(AppLocalizations.of(context).totalLabel, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
            const Spacer(),
            Text(total, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
          ],
        ),
      ],
    );
  }
}

/// جدول الدفعات: الدفعة / النسبة / المبلغ / الحالة.
class _PaymentsTable extends StatelessWidget {
  const _PaymentsTable({required this.payments});

  final List<OmranContractPayment> payments;

  @override
  Widget build(BuildContext context) {
    final head = AppText.of(context).caption.copyWith(color: AppColors.muted);
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 4, child: Text(AppLocalizations.of(context).installmentLabel, style: head)),
            SizedBox(width: AppSize.contractColPercent, child: Text(AppLocalizations.of(context).percentLabel, style: head)),
            SizedBox(
              width: 88,
              child: Text(AppLocalizations.of(context).amountEgpLabel, style: head, textAlign: TextAlign.end),
            ),
            SizedBox(
              width: 72,
              child: Text(AppLocalizations.of(context).stateLabelText, style: head, textAlign: TextAlign.end),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        const Divider(height: 1, color: AppColors.hairline),
        for (final p in payments)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s9),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.dividerSoft)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                            color: AppColors.heading),
                      ),
                      if (p.note != null)
                        Text(p.note!, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 34,
                  child: Text(p.percent ?? '',
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                ),
                SizedBox(
                  width: 88,
                  // المبلغ ووحدته سطر واحد دايمًا: «ج.م» ما بتنزلش تحت.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      p.amount,
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.of(context)
                          .cardTitle.copyWith(color: AppColors.heading),
                    ),
                  ),
                ),
                SizedBox(
                  width: 72,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    // الحالة ممكن تكون كلمتين — بتصغر بدل ما تتقطع.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: OmranStatusPill(label: p.state, tone: p.tone),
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

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});

  final OmranContractStat stat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: AppColors.cardTop,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.iconSquareBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stat.value,
              style: AppText.of(context)
                  .sectionTitle.copyWith(color: AppColors.heading)
                  ),
          const SizedBox(height: AppSpace.s2),
          Text(stat.label, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// كارت التوقيع: حالتين — قبل التوقيع (مساحة توقيع) وبعده (الاسم والتاريخ).
class _SignatureBox extends StatelessWidget {
  const _SignatureBox({
    required this.signed,
    required this.onTap,
    this.signedName,
    this.signedLine,
  });

  final bool signed;
  final VoidCallback? onTap;
  final String? signedName;
  final String? signedLine;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return InkWell(
      onTap: signed ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s14, vertical: AppSpace.s18),
        decoration: BoxDecoration(
          color: signed ? AppColors.successBg : AppColors.cardTop,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(
            color: signed ? AppColors.successBorder : AppColors.dashedBorder,
            width: AppBorder.focus,
          ),
        ),
        child: Column(
          children: [
            Icon(
              signed ? Icons.verified_rounded : Icons.draw_outlined,
              size: AppIconSize.xl,
              color: signed ? AppColors.success : AppColors.labelSection,
            ),
            const SizedBox(height: AppSpace.s6),
            if (!signed) ...[
              Text(AppLocalizations.of(context).signHereWithFinger,
                  style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.labelSection)),
              const SizedBox(height: AppSpace.s14),
              Container(height: 1, color: AppColors.dashedBorder),
              const SizedBox(height: AppSpace.s6),
              Text(AppLocalizations.of(context).nameOnContract, style: text.caption.copyWith(color: AppColors.muted)),
            ] else ...[
              Text(signedName ?? '', style: text.cardTitle.copyWith(color: AppColors.heading)),
              if (signedLine != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s2),
                  child: Text(signedLine!, style: text.caption.copyWith(color: AppColors.muted)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step});

  final String index;
  final OmranAfterStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.warmBorder),
            ),
            alignment: Alignment.center,
            child: Text(index,
                style: AppText.of(context)
                    .cardTitle.copyWith(color: AppColors.heading)
                    .copyWith(color: AppColors.labelSection)),
          ),
          const SizedBox(width: AppSpace.s9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title,
                    style: AppText.of(context).body.copyWith(color: AppColors.body)),
                if (step.note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s1),
                    child: Text(step.note!, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
