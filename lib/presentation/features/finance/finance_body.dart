part of 'finance_screen.dart';

class _FinanceBody extends StatelessWidget {
  const _FinanceBody({required this.snapshot});

  final FinanceSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    final s = Sizes.of(context);
    final text = AppText.of(context);
    final pad = s.d(AppSpace.glassPadH);
    final paidPct = snapshot.contractedEgp <= 0
        ? 0
        : ((snapshot.paidEgp / snapshot.contractedEgp) * 100).round();
    final due = snapshot.firstDue;
    final orders = snapshot.requests.take(2).toList(growable: false);
    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(pad, s.d(8), pad, s.d(24)),
      children: [
        // الكارت الكبير: المتبقي، الشريط، ومدفوع/إجمالي الطلب.
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.remaining,
                textAlign: TextAlign.start,
                style: text.caption.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                f.egp(snapshot.remainingEgp),
                textAlign: TextAlign.start,
                style: text.pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s10),
              PaidProgressBar(paidPct: paidPct),
              const Divider(height: 1, color: AppColors.hairline),
              const SizedBox(height: AppSpace.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Figure(
                      label: l10n.paid,
                      value: f.egp(snapshot.paidEgp),
                      align: CrossAxisAlignment.start,
                    ),
                  ),
                  Expanded(
                    child: _Figure(
                      label: l10n.orderTotal,
                      value: f.egp(snapshot.contractedEgp),
                      align: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s12),
              // البلوك الكريمي: اللي مستحق دلوقتي ويفتح شاشة الدفعات.
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  onTap: due == null
                      ? null
                      : () => context.push(
                            '/request/${due.requestId}/payments',
                          ),
                  child: Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: AppColors.warmBg,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: Row(
                      children: [
                        Text(
                          l10n.due,
                          style: text.caption.copyWith(color: AppColors.warm),
                        ),
                        const SizedBox(width: AppSpace.s10),
                        Text(
                          f.egp(snapshot.dueNowEgp),
                          style: text.cardTitle
                              .copyWith(color: AppColors.heading),
                        ),
                        const Spacer(),
                        if (due != null)
                          const Icon(Icons.chevron_left,
                              size: AppIconSize.base, color: AppColors.warm),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: s.d(14)),
        // شبكة ٢×٢: كل كارت لشاشته.
        Row(
          children: [
            Expanded(
              child: _ShortcutCard(
                icon: const AppGlyph.svg(OmranIcons.list)
                    .build(size: AppIconSize.lg, color: AppColors.warm),
                title: l10n.payments,
                subtitle: l10n.paymentSchedule,
                // جدول الدفعات بيتفتح دايمًا لو فيه طلب؛ «ادفع» بس هو اللي
                // بيقف لما مفيش مستحق.
                onTap: due != null
                    ? () => context.push(
                          '/request/${due.requestId}/payments',
                        )
                    : snapshot.requests.isEmpty
                        ? null
                        : () => context.push(
                              '/request/${snapshot.requests.first.requestId}/payments',
                            ),
              ),
            ),
            SizedBox(width: s.d(11)),
            Expanded(
              child: _ShortcutCard(
                icon: const Icon(Icons.credit_card,
                    size: AppIconSize.lg, color: AppColors.warm),
                title: l10n.pay,
                subtitle: l10n.uploadPaymentProof,
                onTap: due == null
                    ? null
                    : () => context.push('/pay/${due.requestId}/proof'),
              ),
            ),
          ],
        ),
        SizedBox(height: s.d(11)),
        Row(
          children: [
            Expanded(
              child: _ShortcutCard(
                icon: const Icon(Icons.verified_user_outlined,
                    size: AppIconSize.lg, color: AppColors.warm),
                title: l10n.warranty,
                subtitle: l10n.warrantyTerms,
                onTap: () => context.push('/account/warranties'),
              ),
            ),
            SizedBox(width: s.d(11)),
            Expanded(
              child: _ShortcutCard(
                icon: const Icon(Icons.receipt_long_outlined,
                    size: AppIconSize.lg, color: AppColors.warm),
                title: l10n.receipts,
                subtitle: l10n.downloadReceipts,
                onTap: () => context.push('/account/receipts'),
              ),
            ),
          ],
        ),
        SizedBox(height: s.d(18)),
        _SectionLine(
          title: l10n.myRequests,
          trailing: TextButton(
            onPressed: () => context.go('/requests'),
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s2),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              l10n.seeAll,
              style: text.caption.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        SizedBox(height: s.d(10)),
        for (final row in orders) ...[
          _OrderCard(row: row),
          SizedBox(height: s.d(10)),
        ],
        SizedBox(height: s.d(8)),
        _SectionLine(title: l10n.recentPayments),
        SizedBox(height: s.d(10)),
        if (snapshot.recentPayments.isEmpty)
          const _EmptyPayments()
        else
          GlassCard(
            child: Column(
              children: [
                for (var i = 0; i < snapshot.recentPayments.length; i++) ...[
                  if (i > 0)
                    Divider(
                        height: 1, thickness: 1, color: AppColors.glassLine),
                  _PaymentRow(row: snapshot.recentPayments[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// رقم بعنوانه: عنوان صغير فوق ومبلغ تحته.
