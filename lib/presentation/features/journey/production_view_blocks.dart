part of 'production_view.dart';

/// عدّاد المدة: الدايرة على الشمال، وعلى اليمين كاردين زجاجيين بنفس الحجم.
class _DurationBlock extends StatelessWidget {
  const _DurationBlock({
    required this.progress,
    required this.progressValue,
    this.dayNumber,
    this.totalDays,
    this.daysLeft,
    this.deliveryDate,
  });

  final double progress;
  final String progressValue;
  final int? dayNumber;
  final int? totalDays;
  final String? daysLeft;
  final String? deliveryDate;

  bool get _hasDaysLeft => (daysLeft ?? '').trim().isNotEmpty;
  bool get _hasDeliveryDate => (deliveryDate ?? '').trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    final centerText =
        dayNumber == null ? progressValue : formats.digits(dayNumber!);
    final captionText = totalDays == null
        ? null
        : l10n.prodDaysOutOfTotal(formats.digits(totalDays!));
    return SizedBox(
      height: _kRingBlockHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_hasDaysLeft)
                  Expanded(
                    child: _GlassStat(
                      label: l10n.daysRemaining,
                      value: daysLeft!.trim(),
                    ),
                  ),
                if (_hasDaysLeft && _hasDeliveryDate)
                  const SizedBox(height: AppSpace.s12),
                if (_hasDeliveryDate)
                  Expanded(
                    child: _GlassStat(
                      label: l10n.prodExpectedDeliveryLabel,
                      value: deliveryDate!.trim(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          SizedBox(
            width: _kRingSize,
            child: Center(
              child: DayRing(
                key: const ValueKey('duration_bar'),
                value: progress,
                label: dayNumber == null ? null : l10n.prodDayUnit,
                center: centerText,
                caption: captionText,
                size: _kRingSize,
                countTo: dayNumber,
                formatCount: formats.isArabic ? null : (n) => formats.digits(n),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// سطر الطلب المتسلّم: القيمة، وتحتها الملاحظة.
class _DeliveredHeadline extends StatelessWidget {
  const _DeliveredHeadline({required this.value, this.note});

  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final noteText = (note ?? '').trim();
    return Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: text.numeral.copyWith(color: AppColors.heading),
        ),
        if (noteText.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s6),
          Text(
            noteText,
            textAlign: TextAlign.center,
            style: text.caption.copyWith(color: AppColors.faint),
          ),
        ],
      ],
    );
  }
}

/// كارد زجاجي كريمي: أغمق من الصفحة بدرجتين، بشفافية خفيفة ولمعة من فوق.
class _GlassStat extends StatelessWidget {
  const _GlassStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final base =
        Color.lerp(AppColors.canvas, AppColors.accent, _kGlassAccentMix)!
            .withValues(alpha: _kGlassOpacity);
    final sheen =
        Color.alphaBlend(
          AppColors.white.withValues(alpha: _kGlassSheenOpacity),
          base,
        ).withValues(alpha: _kGlassOpacity);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s10,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topCenter,
          end: AlignmentDirectional.bottomCenter,
          colors: [sheen, base],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline.withValues(alpha: 0.9)),
        boxShadow: AppShadow.card,
      ),
      // المحتوى بيصغر بدل ما يفيض لما الخط يتكبّر.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.caption.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpace.s4),
            Text(
              value,
              maxLines: 1,
              // المقاس والوزن من displaySmall في الثيم، وبعيلة التطبيق
              // (NotoSansArabic) لأن الدور ده في الثيم أميري.
              style: text.displaySmall.copyWith(
                fontFamily: AppText.sans,
                color: AppColors.heading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

