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
    required this.orderNumber,
    this.orderType,
    this.submittedAt,
    required this.steps,
    required this.onTrack,
    required this.onShare,
    this.stepsTitle = 'اللي جاي',
    this.reviewEta,
    this.notifyLine,
    this.trackLabel = 'تابع طلبك',
    this.shareLabel = 'شارك PDF',
  });

  final String title;
  final String orderLine;

  /// رقم الطلب الرسمي OM-XXXXXX — بيتكتب كبير في التذكرة زي شاشة الإرسال.
  final String orderNumber;

  /// نوع الطلب والوقت اللي اتبعت فيه — زي ما الإيصال بيعرضهم. لو الاتنين
  /// فاضيين الصف بيتخفي.
  final String? orderType;
  final String? submittedAt;
  final List<OmranSentStep> steps;
  final VoidCallback onTrack;
  final VoidCallback onShare;
  final String stepsTitle;

  /// «خلال ٢٤ ساعة عمل» — بيظهر تحت التذكرة زي ما الشاشة الحالية بتقول.
  final String? reviewEta;

  /// «هيوصلك إشعار أول ما العرض يجهز».
  final String? notifyLine;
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
                  width: AppSize.thumb,
                  height: AppSize.thumb,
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
                  textAlign: TextAlign.center, style: text.sectionTitle.copyWith(color: AppColors.heading)),
              const SizedBox(height: AppSpace.s4),
              Text(orderLine,
                  textAlign: TextAlign.center,
                  style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpace.s16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s14,
                  vertical: AppSpace.s12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.hairline),
                  boxShadow: AppShadow.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text('رقم الطلب', style: text.caption.copyWith(color: AppColors.muted)),
                    ),
                    const SizedBox(height: AppSpace.s6),
                    Center(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          orderNumber,
                          style: text.pageTitle.copyWith(color: AppColors.heading).copyWith(
                            color: AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s16),
                    const _Perforation(),
                    const SizedBox(height: AppSpace.s16),
                    if (orderType != null || submittedAt != null) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (orderType != null)
                            Expanded(
                              child: _SentCell(
                                  label: 'نوع الطلب', value: orderType!),
                            ),
                          if (orderType != null && submittedAt != null)
                            const SizedBox(width: AppSpace.s16),
                          if (submittedAt != null)
                            Expanded(
                              child:
                                  _SentCell(label: 'الوقت', value: submittedAt!),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.s16),
                    ],
                    if (steps.isNotEmpty) ...[
                      Text(stepsTitle, style: text.sectionTitle.copyWith(color: AppColors.heading)),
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
                                    style: AppText.of(context)
                                        .caption
                                        .copyWith(color: AppColors.labelSection)),
                              ),
                              const SizedBox(width: AppSpace.s9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(steps[i].title,
                                        style: text.body.copyWith(color: AppColors.body)
                                            ),
                                    if (steps[i].note != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 1),
                                        child: Text(steps[i].note!,
                                            style: text.caption.copyWith(color: AppColors.muted)),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    ],
                  ),
                ),
              if (reviewEta != null || notifyLine != null) ...[
                const SizedBox(height: AppSpace.s12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s14, vertical: AppSpace.s4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    children: [
                      if (reviewEta != null)
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: AppSpace.s10),
                          child: Row(
                            children: [
                              Text('المراجعة المتوقعة', style: text.caption.copyWith(color: AppColors.muted)),
                              const Spacer(),
                              Text(reviewEta!,
                                  style: text.body.copyWith(color: AppColors.body)
                                      .copyWith(color: AppColors.heading)),
                            ],
                          ),
                        ),
                      if (reviewEta != null && notifyLine != null)
                        const Divider(
                            height: AppBorder.hairline,
                            color: AppColors.dividerSoft),
                      if (notifyLine != null)
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: AppSpace.s10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(notifyLine!,
                                    style: text.caption.copyWith(color: AppColors.muted)
                                        .copyWith(color: AppColors.muted)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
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
                  child: OutlinedButton.icon(
                    onPressed: onShare,
                    icon: const Icon(Icons.ios_share_rounded,
                        size: AppIconSize.md, color: AppColors.primary),
                    label: Text(shareLabel,
                        style: AppText.of(context)
                            .button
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

/// فاصل التذكرة: شرطات قصيرة بمسافة، بيساوي عرض الكارت.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final unit = AppSpace.s7;
        final count = (constraints.maxWidth / (unit * 2)).floor().clamp(1, 80);
        return Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) SizedBox(width: unit),
              Expanded(
                child: Container(
                  height: AppBorder.hairline,
                  color: AppColors.hairline,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// خانة في التذكرة: عنوان صغير فوق قيمة.
class _SentCell extends StatelessWidget {
  const _SentCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.caption.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpace.s6),
        Text(value,
            style: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.heading)),
      ],
    );
  }
}
