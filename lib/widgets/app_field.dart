import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_chip.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

/// Read-only field: small label above a bold value.
class AppFieldDisplay extends StatelessWidget {
  const AppFieldDisplay({
    super.key,
    required this.label,
    required this.value,
    this.hint,
  });

  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: AppSize.fieldMinHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sheetPadH,
        vertical: AppSpace.s9,
      ),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.inputBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.ink2),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            value,
            style: AppText.of(context).body.copyWith(color: AppColors.body),
          ),
          if (hint != null) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              hint!,
              style: AppText.of(context).caption
                  .copyWith(color: AppColors.muted)
                  .copyWith(color: AppColors.ink3),
            ),
          ],
        ],
      ),
    );
  }
}

/// Text input with the same shell as the design field.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.helperText,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    this.obscureText = false,
    this.prefixIcon,
    this.suffix,
    this.inputFormatters,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final String? helperText;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final bool enabled;
  final bool obscureText;
  final IconData? prefixIcon;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.ink2),
          ),
          const SizedBox(height: AppSpace.x1),
        ],
        TextField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          onChanged: onChanged,
          enabled: enabled,
          obscureText: obscureText,
          inputFormatters: inputFormatters,
          autofillHints: autofillHints,
          style: AppText.of(context).body.copyWith(color: AppColors.body),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            helperText: helperText,
            counterText: '',
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }
}

/// Measurement row: label + hint on one side, value and a source pill on the other.
enum FieldSource { measured, estimated, unknown }

class AppMeasurementRow extends StatelessWidget {
  const AppMeasurementRow({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.source,
    required this.onSourceChanged,
    this.optional = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final FieldSource source;
  final ValueChanged<FieldSource> onSourceChanged;
  final bool optional;

  AppPill _pill(AppLocalizations l10n) {
    switch (source) {
      case FieldSource.measured:
        return AppPill(label: l10n.measurementMeasured, tone: AppPillTone.good);
      case FieldSource.estimated:
        return AppPill(
          label: l10n.estimatedMeasurements,
          tone: AppPillTone.warn,
        );
      case FieldSource.unknown:
        return AppPill(
          label: l10n.measurementUnknown,
          tone: AppPillTone.danger,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unknown = source == FieldSource.unknown;
    final pill = _pill(l10n);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s10,
      ),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.inputBorder, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الاسم لوحده في سطر: بياخد العرض كله ويلفّ سطر تاني في
                // الإنجليزي بدل ما يتقص. «اختياري» بينزل جنب السطر الصغير
                // تحته، عشان ما يزنقش الاسم في نص كلمة.
                Text(
                  label,
                  style: AppText.of(context).body.copyWith(color: AppColors.body),
                ),
                const SizedBox(height: AppSpace.s2),
                Row(
                  children: [
                    // السطر الصغير بيلف/بيتقصر بدل ما يزق «اختياري» برّه
                    // الكارت على الموبايل.
                    Flexible(
                      child: Text(
                        hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.of(context).caption
                            .copyWith(color: AppColors.muted)
                            .copyWith(color: AppColors.ink2),
                      ),
                    ),
                    if (optional) ...[
                      const SizedBox(width: AppSpace.x2),
                      AppPill(label: l10n.optional),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          SizedBox(
            width: AppSize.fieldTrailing,
            child: TextField(
              controller: controller,
              enabled: !unknown,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: AppText.of(context).body
                  .copyWith(color: AppColors.body)
                  .copyWith(color: unknown ? AppColors.ink3 : AppColors.ink),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpace.s10,
                  vertical: AppSpace.s8,
                ),
                hintText: '—',
              ),
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          PopupMenuButton<FieldSource>(
            onSelected: onSourceChanged,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: FieldSource.measured,
                child: Text(l10n.measurementMeasured),
              ),
              PopupMenuItem(
                value: FieldSource.estimated,
                child: Text(l10n.estimatedMeasurements),
              ),
              PopupMenuItem(
                value: FieldSource.unknown,
                child: Text(l10n.measurementUnknown),
              ),
            ],
            child: pill,
          ),
        ],
      ),
    );
  }
}
