part of 'inspection_card.dart';

class _InspectionStep extends StatelessWidget {
  const _InspectionStep({required this.index, required this.label});

  final int index;
  final String label;

  static const List<String> _numerals = [
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
    '١٠',
  ];

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: text.body.copyWith(color: AppColors.body),
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Container(
          width: AppSize.stepNode,
          height: AppSize.stepNode,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.stepTint,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.brass.withValues(alpha: 0.55)),
          ),
          child: Text(
            _numerals[(index - 1).clamp(0, _numerals.length - 1)],
            style: text.caption.copyWith(
              color: AppColors.labelSection,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InspectionCta extends StatelessWidget {
  const _InspectionCta({
    required this.label,
    required this.icon,
    this.onPressed,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return SizedBox(
      width: double.infinity,
      height: AppSize.cta,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: enabled ? null : AppColors.chip,
          gradient: enabled
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.ctaTop, AppColors.ctaBottom],
                )
              : null,
          borderRadius: BorderRadius.circular(AppRadius.button),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 12,
                    offset: Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.button),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.button),
            onTap: enabled ? onPressed : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.onPrimary),
                    ),
                  )
                else
                  Text(
                    label,
                    style: AppText.of(context).button.copyWith(
                          color: AppColors.onPrimary,
                          fontSize: AppFont.ctaLabel,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                PositionedDirectional(
                  start: AppSpace.s20,
                  child: Icon(icon, size: AppIconSize.lg, color: AppColors.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InspectionSecondaryCta extends StatelessWidget {
  const _InspectionSecondaryCta({
    required this.label,
    this.onPressed,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;

  /// true: زر بعرض البطاقة (زر تاني تحت الـCTA الأساسي).
  /// false: زر بعرض الكلام بس، وبيتساب على أول السطر جوه الـWrap.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.cta,
      width: expand ? double.infinity : null,
      child: Material(
        color: AppColors.ctaSoft,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.ctaBorder),
            ),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                style: AppText.of(context).button.copyWith(
                      color: AppColors.accent,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// سطر بيوضّح إن الميعاد قرب والشركة هي اللي بتعيد جدولته.
class _LockedNote extends StatelessWidget {
  const _LockedNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      'الميعاد قرب (أقل من ٢٤ ساعة) — كلّمنا في المحادثة والشركة هتعيد الجدولة.',
      style: AppText.of(context).caption.copyWith(color: AppColors.muted),
    );
  }
}
