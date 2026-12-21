import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';
import '../../../widgets/omran_surfaces.dart';

/// «الاستلام والضمان» على السلم: حالة، بطاقة الضمان، تقييم، وزرارين في صف واحد.
class DeliveryView extends StatelessWidget {
  const DeliveryView({
    super.key,
    required this.delivered,
    required this.statusTitle,
    required this.statusBody,
    required this.warrantyRows,
    required this.warrantyNote,
    required this.onRate,
    required this.onSubmitRating,
    required this.onComplaint,
    this.rating = 0,
    this.ratingComment,
    this.rated = false,
  });

  final bool delivered;
  final String statusTitle;
  final String statusBody;

  /// صفوف بطاقة الضمان (مدة الضمان / سارية لحد …).
  final List<OmranKvLine> warrantyRows;
  final String warrantyNote;
  final ValueChanged<int> onRate;
  final VoidCallback onSubmitRating;
  final VoidCallback onComplaint;
  final int rating;

  /// حقل التعليق (اختياري) — بيمسكه الشاشة.
  final Widget? ratingComment;
  final bool rated;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OmranStatusPill(
                      label: delivered ? 'اتسلم' : 'لسه ما اتسجلش',
                      tone: delivered ? OmranPillTone.success : OmranPillTone.warm,
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(statusTitle, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                    const SizedBox(height: AppSpace.s4),
                    Text(statusBody,
                        style: AppText.of(context)
                            .caption.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('بطاقة الضمان', style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                    const SizedBox(height: AppSpace.s4),
                    ...warrantyRows,
                    const SizedBox(height: AppSpace.s6),
                    Text(warrantyNote, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rated ? 'شكراً - قيّمنا تجربتك' : 'قيّم تجربتك',
                        style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                    const SizedBox(height: AppSpace.s8),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          GestureDetector(
                            onTap: rated ? null : () => onRate(i),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                  end: AppSpace.s6),
                              child: Icon(
                                i <= rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: AppIconSize.xxl,
                                color: AppColors.brass,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (ratingComment != null && !rated) ...[
                      const SizedBox(height: AppSpace.s10),
                      ratingComment!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // الزرارين في صف واحد في آخر الشاشة.
        Container(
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
              Expanded(
                child: SizedBox(
                  height: AppSize.button,
                  child: FilledButton(
                    onPressed: rated ? null : onSubmitRating,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
                    child: Text('إرسال التقييم',
                        style: AppText.of(context)
                            .button
                            .copyWith(color: AppColors.onAccent)),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: SizedBox(
                  height: AppSize.button,
                  child: OutlinedButton(
                    // طلب الصيانة بيفتح بعد التسليم بس.
                    onPressed: delivered ? onComplaint : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(
                          color: AppColors.inputBorder, width: AppBorder.focus),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
                    child: Text('طلب صيانة',
                        style: AppText.of(context)
                            .button
                            .copyWith(color: AppColors.primary)),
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

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: child,
    );
  }
}
