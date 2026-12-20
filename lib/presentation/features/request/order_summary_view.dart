import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// بلوك في الملخص: عنوان + صف واحد أو أكتر، وكل صف ليه «تغيير».
class OmranSummaryBlock {
  const OmranSummaryBlock({required this.title, required this.rows});
  final String title;
  final List<String> rows;
}

/// «ملخص الطلب» قبل الإرسال.
class OrderSummaryView extends StatelessWidget {
  const OrderSummaryView({
    super.key,
    required this.readyDone,
    required this.readyTotal,
    required this.blocks,
    required this.onChange,
    required this.onSubmit,
    this.submitLabel = 'إرسال الطلب إلى عمران',
    this.busy = false,
  });

  final int readyDone;
  final int readyTotal;
  final List<OmranSummaryBlock> blocks;

  /// بيتنادى باسم البلوك اللي عايز يتغير.
  final ValueChanged<OmranSummaryBlock> onChange;
  final VoidCallback onSubmit;
  final String submitLabel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final progress =
        readyTotal == 0 ? 0.0 : (readyDone / readyTotal).clamp(0.0, 1.0);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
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
                    Row(
                      children: [
                        Text('$readyDone من $readyTotal جاهزة',
                            style: text.sectionTitle.copyWith(color: AppColors.heading)),
                        const SizedBox(width: AppSpace.s8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.successBg,
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: AppColors.successBorder),
                          ),
                          child: Text(
                            progress >= 1 ? 'جاهز' : 'ناقص',
                            style: text.caption.copyWith(color: AppColors.muted).copyWith( color: AppColors.success),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppColors.stepTrack,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.stepDone),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s10),
              for (final b in blocks) ...[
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
                      Text(b.title, style: text.sectionTitle.copyWith(color: AppColors.heading)),
                      const SizedBox(height: AppSpace.s4),
                      for (var i = 0; i < b.rows.length; i++)
                        Container(
                          padding:
                              const EdgeInsets.symmetric(vertical: AppSpace.s9),
                          decoration: BoxDecoration(
                            border: i == b.rows.length - 1
                                ? null
                                : const Border(
                                    bottom: BorderSide(
                                        color: AppColors.dividerSoft)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(b.rows[i],
                                    style: text.body.copyWith(color: AppColors.body)
                                        .copyWith(color: AppColors.heading)),
                              ),
                              const SizedBox(width: AppSpace.s8),
                              GestureDetector(
                                onTap: () => onChange(b),
                                child: Text('تغيير',
                                    style: text.caption.copyWith(color: AppColors.muted).copyWith(
                                      color: AppColors.accent)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s10),
              ],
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
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SizedBox(
            height: AppSize.button,
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: busy
                  ? const SizedBox(
                      width: AppIconSize.lg,
                      height: AppIconSize.lg,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.onAccent),
                      ),
                    )
                  : Text(submitLabel,
                      style: AppText.of(context)
                          .button
                          .copyWith(color: AppColors.onAccent)),
            ),
          ),
        ),
      ],
    );
  }
}
