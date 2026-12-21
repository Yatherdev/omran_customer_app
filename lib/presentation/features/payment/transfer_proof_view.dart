import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
    this.instructions,
    required this.onMethod,
    required this.onUpload,
    required this.onConfirm,
    this.fileName,
    this.busy = false,
    this.infoNote,
    this.transferNumber = '',
    this.onTransferNumber,
    this.transferLabel = 'رقم عملية التحويل',
    this.transferHint = 'الرقم اللي ظهر لك في تطبيق البنك أو المحفظة',
    this.instructionsTitle = 'تعليمات التحويل',
    this.payeeLabel = 'حوّل على',
    this.walletLabel = 'محفظة إلكترونية',
    this.walletNumber,
    this.instapayLabel = 'إنستاباي',
    this.instapayNumber,
    this.transferNoteLabel = 'البيان',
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
  final String transferLabel;
  final String transferHint;

  /// تعليمات التحويل: الأرقام والبيان والخطوات. الأرقام بتيجي من app_config،
  /// مش متثبتة هنا.
  final String instructionsTitle;
  final String payeeLabel;
  final String walletLabel;
  final String? walletNumber;
  final String instapayLabel;
  final String? instapayNumber;
  final String transferNoteLabel;
  final String? transferNote;
  final List<String> steps;

  /// بينده برقم الحساب لما العميل يدوس على أيقونة النسخ. الشاشة هي اللي
  /// بتنسخ وتوري «اتنسخ». null = الأيقونة مش بتظهر.
  final ValueChanged<String>? onCopy;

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
                      child: Text('طريقة الدفع',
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
                                    size: 16, color: AppColors.success),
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
                label: 'ارفع صورة التحويل',
                hint: 'صورة واضحة فيها المبلغ والتاريخ',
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
                  : Text('أكد التحويل',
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
class _TransferNumberField extends StatelessWidget {
  const _TransferNumberField({
    required this.initial,
    required this.label,
    required this.hint,
    this.onChanged,
  });

  final String initial;
  final String label;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: AppSpace.s6, end: 2),
          child: Text(label, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
        ),
        TextFormField(
          initialValue: initial,
          onChanged: onChanged,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.start,
          style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.heading),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.of(context).caption.copyWith(color: AppColors.muted),
            hintTextDirection: TextDirection.rtl,
            filled: true,
            fillColor: AppColors.inputFill,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s14, vertical: AppSpace.s12),
            constraints: const BoxConstraints(minHeight: AppSize.fieldMinHeight),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              borderSide: const BorderSide(color: AppColors.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              borderSide: const BorderSide(color: AppColors.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
              borderSide: const BorderSide(
                  color: AppColors.primary, width: AppBorder.focus),
            ),
          ),
        ),
      ],
    );
  }
}

/// تعليمات التحويل: المبلغ، حسابات الاستلام، البيان، والخطوات المرقّمة.
/// من غيرها العميل مش عارف يحوّل فين ولا يكتب إيه في البيان.
class _Instructions extends StatelessWidget {
  const _Instructions({
    required this.title,
    required this.amountLabel,
    required this.amount,
    required this.payeeLabel,
    required this.walletLabel,
    required this.walletNumber,
    required this.instapayLabel,
    required this.instapayNumber,
    required this.noteLabel,
    required this.note,
    required this.steps,
    this.onCopy,
  });

  final String title;
  final String amountLabel;
  final String amount;
  final String payeeLabel;
  final String walletLabel;
  final String? walletNumber;
  final String instapayLabel;
  final String? instapayNumber;
  final String noteLabel;
  final String? note;
  final List<String> steps;

  /// بينده برقم الحساب لما العميل يدوس على أيقونة النسخ. الشاشة هي اللي
  /// بتنسخ وتوري «اتنسخ». null = الأيقونة مش بتظهر.
  final ValueChanged<String>? onCopy;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      width: double.infinity,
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
          Text(title, style: text.sectionTitle.copyWith(color: AppColors.heading)),
          const SizedBox(height: AppSpace.s10),
          _InstructionRow(
            label: amountLabel,
            value: amount,
            ltr: true,
          ),
          _InstructionRow(
            label: payeeLabel,
            value: null,
          ),
          if (walletNumber != null)
            _InstructionRow(
              label: walletLabel,
              value: walletNumber,
              ltr: true,
              indented: true,
              onCopy: onCopy,
            ),
          if (instapayNumber != null)
            _InstructionRow(
              label: instapayLabel,
              value: instapayNumber,
              ltr: true,
              indented: true,
              onCopy: onCopy,
            ),
          if (note != null)
            _InstructionRow(
              label: noteLabel,
              value: note,
              indented: false,
            ),
          if (steps.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s12),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: EdgeInsets.only(
                    bottom: i == steps.length - 1 ? 0 : AppSpace.s8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.warmBorder),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: AppText.of(context)
                            .caption
                            .copyWith(color: AppColors.labelSection),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          steps[i],
                          style: text.caption.copyWith(color: AppColors.muted).copyWith(
                            color: AppColors.body),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _InstructionRow extends StatelessWidget {
  const _InstructionRow({
    required this.label,
    required this.value,
    this.ltr = false,
    this.indented = false,
    this.onCopy,
  });

  final String label;
  final String? value;
  final bool ltr;
  final bool indented;
  final ValueChanged<String>? onCopy;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: AppSpace.s6,
        end: indented ? AppSpace.s10 : 0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: text.caption.copyWith(color: AppColors.muted).copyWith(
                color: indented ? AppColors.faint : AppColors.body,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          if (value != null)
            Text(
              value!,
              textDirection: ltr ? TextDirection.ltr : null,
              style: text.caption.copyWith(color: AppColors.muted).copyWith(
                color: AppColors.heading),
            ),
          if (value != null && onCopy != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpace.s6),
              child: InkWell(
                onTap: () => onCopy!(value!),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s4),
                  child: Icon(
                    Icons.copy_rounded,
                    size: AppIconSize.sm,
                    color: AppColors.faint,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// تعليمات الدفع: نص حر من المالك. الأسطر والمسافات بتتساب زي ما هو كاتبها
/// (بعد trim)، والروابط بتتحوّل ضغطة تفتح المتصفح.
class _InstructionsBlock extends StatefulWidget {
  const _InstructionsBlock({required this.text});

  final String text;

  @override
  State<_InstructionsBlock> createState() => _InstructionsBlockState();
}

class _InstructionsBlockState extends State<_InstructionsBlock> {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final text = AppText.of(context).body.copyWith(
          color: AppColors.textPrimary,
          height: 1.7,
        );
    final spans = <InlineSpan>[];
    for (final part in splitInstructionLinks(widget.text)) {
      if (!part.isLink) {
        spans.add(TextSpan(text: part.text));
        continue;
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () => launchUrl(Uri.parse(part.text),
            mode: LaunchMode.externalApplication);
      _recognizers.add(recognizer);
      spans.add(TextSpan(
        text: part.text,
        recognizer: recognizer,
        style: TextStyle(
          color: AppColors.primary,
          decoration: TextDecoration.underline,
        ),
      ));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s14, vertical: AppSpace.s12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Text.rich(TextSpan(children: spans), style: text),
    );
  }
}

/// جزء من نص التعليمات: نص عادي أو رابط.
class InstructionPart {
  const InstructionPart(this.text, {this.isLink = false});

  final String text;
  final bool isLink;
}

/// بيقسّم نص التعليمات لأجزاء، واللينكات (http/https/www) تبقى جزء لوحدها
/// عشان تتحوّل ضغطة. الباقي زي ما هو بالحرف.
List<InstructionPart> splitInstructionLinks(String text) {
  final pattern = RegExp(
    r'(https?://[^\s]+|www\.[^\s]+|[a-z0-9-]+(?:\.[a-z0-9-]+)+/[^\s]*)',
    caseSensitive: false,
  );
  final out = <InstructionPart>[];
  var last = 0;
  for (final m in pattern.allMatches(text)) {
    if (m.start > last) {
      out.add(InstructionPart(text.substring(last, m.start)));
    }
    out.add(InstructionPart(m.group(0)!, isLink: true));
    last = m.end;
  }
  if (last < text.length) out.add(InstructionPart(text.substring(last)));
  if (out.isEmpty) out.add(InstructionPart(text));
  return out;
}
