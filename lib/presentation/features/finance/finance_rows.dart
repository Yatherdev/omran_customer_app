part of 'finance_screen.dart';

class _Figure extends StatelessWidget {
  const _Figure({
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

/// عنوان سكشن بخط رفيع على الشمال.
class _SectionLine extends StatelessWidget {
  const _SectionLine({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: AppText.of(
            context,
          ).cardTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(width: AppSpace.s10),
        const Expanded(child: Divider(height: 1, color: AppColors.hairline)),
        if (trailing != null) ...[const SizedBox(width: AppSpace.s6), trailing!],
      ],
    );
  }
}

/// كارت اختصار: أيقونة في مربع + عنوان + سطر شرح.
class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // الكارت المقفول: الخط باهت بس — الخلفية والإطار زي ما هما.
    final active = onTap != null;
    final titleColor = active ? AppColors.heading : AppColors.disabledText;
    final subtitleColor = active ? AppColors.muted : AppColors.disabledText;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.thumb),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Center(child: icon),
              ),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.cardTitle.copyWith(color: titleColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      subtitle,
                      style: text.caption.copyWith(color: subtitleColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// كارت الطلب: أيقونة، اسم الشغل، رقم الطلب، وشيب لو عليه دفعة مستحقة.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.row});

  final FinanceRequestRow row;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final l10n = AppLocalizations.of(context);
    final title = l10n.localeName == 'en'
        ? localizedRoomNameFromArabic(l10n, row.titleAr, isArabic: false)
        : row.titleAr;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/request/${row.requestId}'),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              GlassIconSquare(glyph: AppGlyph.svg(_roomIcon(row)), size: 38),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.cardTitle.copyWith(color: AppColors.heading),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      row.orderNumber,
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (row.dueNowCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s8,
                    vertical: AppSpace.s3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warmBg,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Text(
                    uiCopy(l10n, ar: 'مستحق عليك', en: 'Due now'),
                    style: text.caption.copyWith(color: AppColors.warm),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _roomIcon(FinanceRequestRow row) =>
      row.roomsCount > 0 ? OmranIcons.bed : OmranIcons.chair;
}

/// مفيش مدفوعات لسه: بلوك بإطار متقطع.
class _EmptyPayments extends StatelessWidget {
  const _EmptyPayments();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const DashedBorderPainter(
        color: AppColors.oak400,
        radius: 16,
        strokeWidth: 1.2,
        dash: 5,
        gap: 4,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s24),
        child: Text(
          uiCopy(
            AppLocalizations.of(context),
            ar: 'لسه مفيش دفعات — أول إثبات دفع هيظهر هنا.',
            en: 'No payments yet — the first proof of payment will show here.',
          ),
          textAlign: TextAlign.center,
          style: AppText.of(
            context,
          ).caption.copyWith(color: AppColors.quietText),
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.row});

  final FinancePaymentRow row;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    final date = f.date(row.paidAt);
    return InkWell(
      onTap: () => context.push('/payment/${row.paymentId}/receipt'),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(
          vertical: s.d(AppSpace.glassRowPadV),
        ),
        child: Row(
          children: [
            const GlassIconSquare(glyph: AppGlyph.lucide(AppGlyphs.download)),
            SizedBox(width: s.d(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paymentKindTitleFor(row.kind, isArabic: f.isArabic),
                    style: text.cardTitle.copyWith(color: AppColors.glassInk),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: s.d(3)),
                  Text(
                    date.isEmpty
                        ? row.orderNumber
                        : '$date • ${row.orderNumber}',
                    style: text.caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.glassFaint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: s.d(12)),
            SizedBox(
              width: s.d(84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.egp(row.amountEgp),
                    style: text.cardTitle
                        .copyWith(color: AppColors.glassInk)
                        .copyWith(color: AppColors.accent),
                  ),
                  SizedBox(height: s.d(3)),
                  Text(
                    row.receiptNo == null
                        ? uiCopy(l10n, ar: 'إيصال', en: 'Receipt')
                        : uiCopy(
                            l10n,
                            ar: 'إيصال ${row.receiptNo}',
                            en: 'Receipt ${row.receiptNo}',
                          ),
                    style: text.caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.glassFaint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
