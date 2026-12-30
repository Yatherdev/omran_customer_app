part of 'legal_shared.dart';

class _Footer extends StatelessWidget {
  const _Footer({
    required this.updatedLabel,
    required this.versionLabel,
    required this.owner,
  });

  final String updatedLabel;
  final String versionLabel;
  final String owner;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      children: [
        Container(height: AppBorder.hairline, color: AppColors.hairline),
        const SizedBox(height: AppSpace.s12),
        Text(
          '$versionLabel · $updatedLabel',
          style: text.caption
              .copyWith(color: AppColors.muted)
              .copyWith(color: AppColors.muted)
              .copyWith(color: AppColors.muted)
              .copyWith(color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          owner,
          style: text.caption
              .copyWith(color: AppColors.muted)
              .copyWith(color: AppColors.muted)
              .copyWith(color: AppColors.muted)
              .copyWith(color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// شريط سفلي: تنزيل PDF وطباعة.
class _Actions extends StatelessWidget {
  const _Actions({required this.onDownload, required this.onPrint});

  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s10,
        AppSpace.screenPadding,
        AppSpace.s14,
      ),
      decoration: const BoxDecoration(
        color: AppColors.page,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          if (onPrint != null)
            Expanded(
              child: SizedBox(
                height: AppSize.button,
                child: OutlinedButton.icon(
                  onPressed: onPrint,
                  icon: const Icon(
                    Icons.print_outlined,
                    size: AppIconSize.md,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    uiCopy(
                      AppLocalizations.of(context),
                      ar: 'اطبع',
                      en: 'Print',
                    ),
                    style: AppText.of(
                      context,
                    ).button.copyWith(color: AppColors.primary),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.inputBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
            ),
          if (onPrint != null && onDownload != null)
            const SizedBox(width: AppSpace.s8),
          if (onDownload != null)
            Expanded(
              child: SizedBox(
                height: AppSize.button,
                child: FilledButton.icon(
                  onPressed: onDownload,
                  icon: const Icon(
                    Icons.download_rounded,
                    size: AppIconSize.md,
                    color: AppColors.onAccent,
                  ),
                  label: Text(
                    uiCopy(
                      AppLocalizations.of(context),
                      ar: 'نزّل PDF',
                      en: 'Download PDF',
                    ),
                    style: AppText.of(
                      context,
                    ).button.copyWith(color: AppColors.onAccent),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// شريط تقدّم القراية: بيتملى من بداية السطر (يمين في RTL) للآخر.
/// LinearProgressIndicator بيرسم من الشمال على طول، فبنبنيه بنفسنا.
class _ReadProgress extends StatelessWidget {
  const _ReadProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 3,
      color: AppColors.stepTrack,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          heightFactor: 1,
          child: const ColoredBox(color: AppColors.stepDone),
        ),
      ),
    );
  }
}
