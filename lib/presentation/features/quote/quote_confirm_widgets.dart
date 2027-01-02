part of 'quote_confirm_sheet.dart';

class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.fastest,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool fastest;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        // الارتفاع من المحتوى: العنوان + الوصف + الهامش، مش رقم ثابت.
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
        decoration: BoxDecoration(
          color: selected ? AppColors.cardTop : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.hairline,
          ),
        ),
        child: Row(
          children: [
            // Radio at the leading (right in RTL)
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.quietLine,
                  width: selected ? 2 : 1.5,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // الـpill جنب العنوان على اليمين، مش مرمية على الشمال.
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: AppText.of(
                            context,
                          ).cardTitle.copyWith(color: AppColors.heading),
                        ),
                      ),
                      if (fastest) ...[
                        const SizedBox(width: AppSpace.s6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s8,
                            vertical: AppSpace.s2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.fastestChipBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.quietLine),
                          ),
                          child: Text(
                            AppLocalizations.of(context).fastestOption,
                            style: AppText.of(
                              context,
                            ).caption.copyWith(color: AppColors.labelSection),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    subtitle,
                    style: AppText.of(
                      context,
                    ).caption.copyWith(color: AppColors.quietText),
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

/// نص الشروط كامل، بيتقرا في شيت بيتزحلق.
class _TermsSheet extends StatelessWidget {
  const _TermsSheet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpace.s10),
            Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.quietLine,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSpace.s14),
            Text(
              AppLocalizations.of(context).termsAndConditions,
              style: AppText.of(
                context,
              ).cardTitle.copyWith(color: AppColors.heading),
            ),
            const SizedBox(height: AppSpace.s10),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.body),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: Material(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  onTap: () => Navigator.of(context).pop(),
                  child: Center(
                    child: Text(
                      AppLocalizations.of(context).confirmOk,
                      style: AppText.of(
                        context,
                      ).cardTitle.copyWith(color: AppColors.onDarkSoft),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
