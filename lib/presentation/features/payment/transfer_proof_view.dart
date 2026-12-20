import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';

/// طريقة دفع واحدة في القايمة.
class OmranPayMethod {
  const OmranPayMethod({
    required this.id,
    required this.label,
    required this.value,
    this.selected = false,
  });

  final String id;
  final String label;

  /// القيمة المعروضة (عنوان إنستاباي أو رقم المحفظة)، أو '—'.
  final String value;
  final bool selected;
}

/// «إثبات التحويل» على السلم: المبلغ، طريقة الدفع، رفع الصورة، وزرار التأكيد.
class TransferProofView extends StatelessWidget {
  const TransferProofView({
    super.key,
    required this.amountLabel,
    required this.amount,
    required this.amountNote,
    required this.methods,
    required this.onMethod,
    required this.onUpload,
    required this.onConfirm,
    this.fileName,
    this.busy = false,
    this.infoNote,
  });

  final String amountLabel;
  final String amount;
  final String amountNote;
  final List<OmranPayMethod> methods;
  final ValueChanged<String> onMethod;
  final VoidCallback onUpload;
  final VoidCallback onConfirm;
  final String? fileName;
  final bool busy;
  final String? infoNote;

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
              OmranAmountBlock(
                label: amountLabel,
                amount: amount,
                note: amountNote,
              ),
              const SizedBox(height: AppSpace.s12),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s14, vertical: AppSpace.s4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.hairline),
                  boxShadow: AppShadow.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s10),
                      child: Text('طريقة الدفع',
                          style: AppText.of(context).section),
                    ),
                    for (var i = 0; i < methods.length; i++)
                      InkWell(
                        onTap: () => onMethod(methods[i].id),
                        child: OmranKvLine(
                          label: methods[i].label,
                          value: methods[i].selected
                              ? 'مختار'
                              : (methods[i].value.isEmpty
                                  ? '—'
                                  : methods[i].value),
                          last: i == methods.length - 1,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              OmranUploadBox(
                label: 'ارفع صورة التحويل',
                hint: 'صورة واضحة فيها المبلغ والتاريخ',
                onTap: onUpload,
                fileName: fileName,
              ),
              if (infoNote != null) ...[
                const SizedBox(height: AppSpace.s10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s11, vertical: AppSpace.s10),
                  decoration: BoxDecoration(
                    color: AppColors.cardTop,
                    borderRadius: BorderRadius.circular(AppRadius.banner),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded,
                          size: AppIconSize.md, color: AppColors.primary),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(infoNote!,
                            style: AppText.of(context)
                                .caption
                                .copyWith(fontSize: AppFont.caption)),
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
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SizedBox(
            height: AppSize.button,
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : onConfirm,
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
                  : Text('أكد التحويل',
                      style: AppType.of(context)
                          .button
                          .copyWith(color: AppColors.onAccent)),
            ),
          ),
        ),
      ],
    );
  }
}
