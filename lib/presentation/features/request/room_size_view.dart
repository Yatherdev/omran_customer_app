import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// مصدر الرقم: مقيس أو تقديري أو لسه.
enum OmranMeasureSource { measured, estimated, missing }

/// حقل مقاس واحد.
class OmranSizeField {
  const OmranSizeField({
    required this.id,
    required this.label,
    this.value,
    this.unit = 'سم',
    this.source = OmranMeasureSource.missing,
  });

  final String id;
  final String label;
  final String? value;
  final String unit;
  final OmranMeasureSource source;
}

/// «المقاسات»: كل حقل في سطر، والقيمة والوحدة ومصدرها جنب بعض.
class RoomSizeView extends StatelessWidget {
  const RoomSizeView({
    super.key,
    required this.intro,
    required this.fields,
    required this.onEdit,
    required this.onMeasureByOmran,
    required this.onDone,
    this.measureByOmran = false,
    this.doneLabel = 'كمّل للأسئلة',
  });

  final String intro;
  final List<OmranSizeField> fields;
  final ValueChanged<OmranSizeField> onEdit;
  final VoidCallback onMeasureByOmran;
  final VoidCallback onDone;
  final bool measureByOmran;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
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
              Text(intro,
                  style: text.caption.copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpace.s10),
              for (final f in fields) ...[
                InkWell(
                  onTap: () => onEdit(f),
                  borderRadius: BorderRadius.circular(AppRadius.row),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s11, vertical: AppSpace.s9),
                    decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius: BorderRadius.circular(AppRadius.row),
                      border: Border.all(color: AppColors.inputBorder),
                    ),
                    child: Row(
                      children: [
                        Text(f.label,
                            style: text.caption
                                .copyWith(color: AppColors.fieldLabel)),
                        const Spacer(),
                        if ((f.value ?? '').isNotEmpty) ...[
                          Text(f.value!,
                              style: text.bodyMedium.copyWith(
                                  color: AppColors.heading,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: AppSpace.s3),
                          Text(f.unit, style: text.tiny),
                          const SizedBox(width: AppSpace.s6),
                        ],
                        _SourceChip(source: f.source),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.s8),
              ],
              const SizedBox(height: AppSpace.s4),
              InkWell(
                onTap: onMeasureByOmran,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s11, vertical: AppSpace.s9),
                  decoration: BoxDecoration(
                    color:
                        measureByOmran ? AppColors.accentSoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: measureByOmran
                          ? AppColors.primary
                          : AppColors.inputBorder,
                      width: AppBorder.focus,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.straighten_rounded,
                          size: AppIconSize.sm,
                          color: measureByOmran
                              ? AppColors.primary
                              : AppColors.fieldLabel),
                      const SizedBox(width: AppSpace.s6),
                      Text('عمران يقيس',
                          style: text.caption.copyWith(
                            color: measureByOmran
                                ? AppColors.primary
                                : AppColors.body,
                            fontWeight: measureByOmran
                                ? FontWeight.w700
                                : FontWeight.w400,
                          )),
                    ],
                  ),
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
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SizedBox(
            height: AppSize.button,
            width: double.infinity,
            child: FilledButton(
              onPressed: onDone,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: Text(doneLabel,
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

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.source});

  final OmranMeasureSource source;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    late final String label;
    switch (source) {
      case OmranMeasureSource.measured:
        bg = AppColors.successTint;
        fg = AppColors.success;
        border = AppColors.successBorder;
        label = 'مقيس';
      case OmranMeasureSource.estimated:
        bg = AppColors.warmBg;
        fg = AppColors.warm;
        border = AppColors.warmBorder;
        label = 'تقديري';
      case OmranMeasureSource.missing:
        bg = AppColors.cardTop;
        fg = AppColors.disabledText;
        border = AppColors.iconSquareBorder;
        label = 'لسه';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Text(label,
          style: AppText.of(context).tiny.copyWith(fontSize: AppFont.chip, color: fg)),
    );
  }
}
