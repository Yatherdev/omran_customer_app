import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';

/// «العقد» على السلم: أطراف، بنود مرقّمة، الإجمالي، وزرارين.
class ContractView extends StatelessWidget {
  const ContractView({
    super.key,
    required this.parties,
    required this.terms,
    required this.totalLabel,
    required this.total,
    required this.totalNote,
    required this.onConfirm,
    required this.onDownload,
    this.busy = false,
  });

  final List<OmranKvLine> parties;
  final List<String> terms;
  final String totalLabel;
  final String total;
  final String totalNote;
  final VoidCallback onConfirm;
  final VoidCallback onDownload;
  final bool busy;

  @override
  Widget build(BuildContext context) {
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
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('أطراف العقد', style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                    const SizedBox(height: AppSpace.s4),
                    ...parties,
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('البنود', style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                    const SizedBox(height: AppSpace.s6),
                    if (terms.isEmpty)
                      Text(
                        'مفيش بنود متسجلة على العقد ده لسه. الورشة بتضيفها '
                        'مع العقد، وهتظهر هنا أول ما تتسجل.',
                        style: AppText.of(context)
                            .caption.copyWith(color: AppColors.muted),
                      )
                    else
                      for (var i = 0; i < terms.length; i++)
                        _TermRow(index: '${i + 1}', text: terms[i]),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              OmranAmountBlock(
                label: totalLabel,
                amount: total,
                note: totalNote,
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
                    onPressed: busy ? null : onConfirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
                    child: Text('تأكيد العقد',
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
                    onPressed: onDownload,
                    icon: const Icon(Icons.picture_as_pdf_outlined,
                        size: AppIconSize.md, color: AppColors.primary),
                    label: Text('تحميل PDF',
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

class _TermRow extends StatelessWidget {
  const _TermRow({required this.index, required this.text});

  final String index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.iconSquareBorder),
            ),
            alignment: Alignment.center,
            child: Text(index,
                style: AppText.of(context)
                    .caption
                    .copyWith(color: AppColors.labelSection)),
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text(text,
                style: AppText.of(context).body.copyWith(color: AppColors.body)),
          ),
        ],
      ),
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
