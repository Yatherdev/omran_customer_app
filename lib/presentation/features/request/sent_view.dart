import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// خطوة في «اللي جاي».
class OmranSentStep {
  const OmranSentStep({required this.title, this.note});
  final String title;
  final String? note;
}

/// شاشة «استلمنا طلبك» على السلم.
class SentView extends StatelessWidget {
  const SentView({
    super.key,
    required this.title,
    required this.orderLine,
    required this.steps,
    required this.onTrack,
    required this.onShare,
    this.stepsTitle = 'اللي جاي',
    this.trackLabel = 'تابع طلبك',
    this.shareLabel = 'شارك PDF',
  });

  final String title;
  final String orderLine;
  final List<OmranSentStep> steps;
  final VoidCallback onTrack;
  final VoidCallback onShare;
  final String stepsTitle;
  final String trackLabel;
  final String shareLabel;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              AppSpace.s24,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.successBorder),
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: AppIconSize.xxxl, color: AppColors.success),
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              Text(title,
                  textAlign: TextAlign.center, style: text.section),
              const SizedBox(height: AppSpace.s4),
              Text(orderLine,
                  textAlign: TextAlign.center,
                  style: text.caption.copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpace.s16),
              if (steps.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpace.s14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.hairline),
                    boxShadow: AppShadow.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stepsTitle, style: text.section),
                      const SizedBox(height: AppSpace.s4),
                      for (var i = 0; i < steps.length; i++)
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: AppSpace.s6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: AppColors.accentSoft,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: AppColors.warmBorder),
                                ),
                                alignment: Alignment.center,
                                child: Text('${i + 1}',
                                    style: AppType.of(context)
                                        .pill
                                        .copyWith(color: AppColors.labelSection)),
                              ),
                              const SizedBox(width: AppSpace.s9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(steps[i].title,
                                        style: text.body
                                            .copyWith(height: 1.5)),
                                    if (steps[i].note != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 1),
                                        child: Text(steps[i].note!,
                                            style: text.tiny),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenPadding,
            AppSpace.s10,
            AppSpace.screenPadding,
            AppSpace.s14,
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: AppSize.button,
                  child: FilledButton(
                    onPressed: onTrack,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
                    child: Text(trackLabel,
                        style: AppType.of(context)
                            .button
                            .copyWith(color: AppColors.onAccent)),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: SizedBox(
                  height: AppSize.button,
                  child: OutlinedButton.icon(
                    onPressed: onShare,
                    icon: const Icon(Icons.ios_share_rounded,
                        size: AppIconSize.md, color: AppColors.primary),
                    label: Text(shareLabel,
                        style: AppType.of(context)
                            .buttonSecondary
                            .copyWith(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(
                          color: AppColors.inputBorder, width: AppBorder.focus),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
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
