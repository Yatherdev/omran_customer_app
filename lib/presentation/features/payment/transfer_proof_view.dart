import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/omran_kit.dart';

part 'transfer_proof_fields.dart';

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
    this.instructions,
    required this.onMethod,
    required this.onUpload,
    required this.onConfirm,
    this.fileName,
    this.busy = false,
    this.infoNote,
    this.transferNumber = '',
    this.onTransferNumber,
    this.transferLabel,
    this.transferHint,
    this.instructionsTitle,
    this.payeeLabel,
    this.walletLabel,
    this.walletNumber,
    this.instapayLabel,
    this.instapayNumber,
    this.transferNoteLabel,
    this.transferNote,
    this.steps = const <String>[],
    this.onCopy,
  });

  final String amountLabel;
  final String amount;
  final String amountNote;
  final List<OmranPayMethod> methods;

  /// تعليمات الدفع من app_config — فاضية معناها مفيش بلوك خالص.
  final String? instructions;
  final ValueChanged<String> onMethod;
  final VoidCallback onUpload;
  final VoidCallback onConfirm;
  final String? fileName;
  final bool busy;
  final String? infoNote;

  /// رقم عملية التحويل اللي العميل بيلاقيه في تطبيق البنك/المحفظة.
  /// البنك بيحتاجه عشان يطابق الدفعة، فمكانه هنا مش في الملاحظات.
  final String transferNumber;
  final ValueChanged<String>? onTransferNumber;
  final String? transferLabel;
  final String? transferHint;

  /// تعليمات التحويل: الأرقام والبيان والخطوات. الأرقام بتيجي من app_config،
  /// مش متثبتة هنا.
  final String? instructionsTitle;
  final String? payeeLabel;
  final String? walletLabel;
  final String? walletNumber;
  final String? instapayLabel;
  final String? instapayNumber;
  final String? transferNoteLabel;
  final String? transferNote;
  final List<String> steps;

  /// بينده برقم الحساب لما العميل يدوس على أيقونة النسخ. الشاشة هي اللي
  /// بتنسخ وتوري «اتنسخ». null = الأيقونة مش بتظهر.
  final ValueChanged<String>? onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final transferLabel = this.transferLabel ?? l10n.transferReferenceLabel;
    final transferHint = this.transferHint ?? l10n.transferRefHint;
    final instructionsTitle = this.instructionsTitle ?? l10n.transferInstructions;
    final payeeLabel = this.payeeLabel ?? l10n.transferTo;
    final walletLabel = this.walletLabel ?? l10n.walletLabel;
    final instapayLabel = this.instapayLabel ?? l10n.payInstapay;
    final transferNoteLabel = this.transferNoteLabel ?? l10n.statementLabel;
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
              OmranAmountBlock(
                label: amountLabel,
                amount: amount,
                note: amountNote,
              ),
              if (instructions != null && instructions!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                _InstructionsBlock(text: instructions!.trim()),
              ],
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
                      child: Text(AppLocalizations.of(context).paymentMethodLabel,
                          style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                    ),
                    for (var i = 0; i < methods.length; i++)
                      InkWell(
                        onTap: () => onMethod(methods[i].id),
                        // الرقم بيفضل ظاهر دايمًا، والاختيار بيتعلّم بعلامة صح.
                        child: Row(
                          children: [
                            if (methods[i].selected)
                              const Padding(
                                padding: EdgeInsetsDirectional.only(
                                    end: AppSpace.s6),
                                child: Icon(Icons.check,
                                    size: AppIconSize.md, color: AppColors.success),
                              ),
                            Expanded(
                              child: OmranKvLine(
                                label: methods[i].label,
                                value: methods[i].value.isEmpty
                                    ? '—'
                                    : methods[i].value,
                                last: i == methods.length - 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              _Instructions(
                title: instructionsTitle,
                amountLabel: amountLabel,
                amount: amount,
                payeeLabel: payeeLabel,
                walletLabel: walletLabel,
                walletNumber: walletNumber,
                instapayLabel: instapayLabel,
                instapayNumber: instapayNumber,
                noteLabel: transferNoteLabel,
                note: transferNote,
                steps: steps,
                onCopy: onCopy,
              ),
              const SizedBox(height: AppSpace.s12),
              OmranUploadBox(
                label: AppLocalizations.of(context).uploadTransferImage,
                hint: AppLocalizations.of(context).clearImageHint,
                onTap: onUpload,
                fileName: fileName,
              ),
              const SizedBox(height: AppSpace.s12),
              _TransferNumberField(
                initial: transferNumber,
                label: transferLabel,
                hint: transferHint,
                onChanged: onTransferNumber,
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
                        child: Text(
                          infoNote!,
                          style: AppText.of(context).caption.copyWith(color: AppColors.muted),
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
                  : Text(AppLocalizations.of(context).confirmTransfer,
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

/// حقل رقم عملية التحويل — نفس شكل حقول التطبيق (fill + حد رفيع + ارتفاع الحقل).
