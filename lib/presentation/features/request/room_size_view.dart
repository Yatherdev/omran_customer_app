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
    this.controller,
  });

  final String id;
  final String label;
  final String? value;
  final String unit;
  final OmranMeasureSource source;

  /// كونترولر الكتابة المباشرة في الحقل. لو null بيتكتب [value] كنص ثابت.
  final TextEditingController? controller;
}

/// «المقاسات»: كل حقل في سطر، والقيمة والوحدة ومصدرها جنب بعض.
class RoomSizeView extends StatelessWidget {
  const RoomSizeView({
    super.key,
    required this.intro,
    required this.fields,
    required this.onValueChanged,
    required this.onSourceChanged,
    required this.onMeasureByOmran,
    required this.onDone,
    this.measureByOmran = false,
    this.doneLabel = 'كمّل للأسئلة',
    this.areaLabel,
    this.areaNote,
    this.planLengthLabel,
    this.planWidthLabel,
  });

  final String intro;
  final List<OmranSizeField> fields;
  /// الكتابة المباشرة في الحقل.
  final void Function(OmranSizeField field, String value) onValueChanged;

  /// الضغط على شيب المصدر: مقيس ← تقديري ← مقيس.
  final void Function(OmranSizeField field, OmranMeasureSource source)
      onSourceChanged;
  final VoidCallback onMeasureByOmran;
  final VoidCallback onDone;
  final bool measureByOmran;
  final String doneLabel;

  /// «٨٫٨ م²» — المساحة التقريبية من الطول × العرض. لو null مش بتظهر.
  final String? areaLabel;

  /// سطر صغير تحت المساحة: «بتحسب من الطول × العرض».
  final String? areaNote;

  /// رسمة الأوضة المبسطة: الطول فوق والعرض على الجنب («٣٤٠ سم» / «٢٦٠ سم»).
  /// بتتحرك مع الأرقام المكتوبة.
  final String? planLengthLabel;
  final String? planWidthLabel;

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
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s11, vertical: AppSpace.s4),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    border: Border.all(
                      color: measureByOmran
                          ? AppColors.inputBorder
                          : AppColors.inputBorder,
                      width: AppBorder.hairline,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(f.label,
                          style: text.caption
                              .copyWith(color: AppColors.fieldLabel)),
                      const Spacer(),
                      SizedBox(
                        width: AppSpace.s48 + AppSpace.s16,
                        child: TextField(
                          controller: f.controller,
                          enabled: !measureByOmran,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.end,
                          textDirection: TextDirection.ltr,
                          style: text.bodyMedium.copyWith(
                            color: AppColors.heading,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: measureByOmran ? '—' : 'اكتب',
                            hintStyle: text.caption
                                .copyWith(color: AppColors.disabledText),
                            contentPadding: const EdgeInsets.symmetric(
                                vertical: AppSpace.s8),
                          ),
                          onChanged: (v) => onValueChanged(f, v),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s3),
                      Text(f.unit, style: text.tiny),
                      const SizedBox(width: AppSpace.s6),
                      GestureDetector(
                        onTap: measureByOmran
                            ? null
                            : () => onSourceChanged(
                                  f,
                                  f.source == OmranMeasureSource.measured
                                      ? OmranMeasureSource.estimated
                                      : OmranMeasureSource.measured,
                                ),
                        behavior: HitTestBehavior.opaque,
                        child: _SourceChip(
                          source: measureByOmran
                              ? OmranMeasureSource.measured
                              : f.source,
                          labelOverride: measureByOmran ? 'عمران يقيس' : null,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s8),
              ],
              if (planLengthLabel != null && planWidthLabel != null)
                _RoomPlan(
                  lengthLabel: planLengthLabel!,
                  widthLabel: planWidthLabel!,
                ),
              if (areaLabel != null) ...[
                const SizedBox(height: AppSpace.s4),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s12, vertical: AppSpace.s10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.square_foot_rounded,
                          size: AppIconSize.base,
                          color: AppColors.labelSection),
                      const SizedBox(width: AppSpace.s8),
                      Text('المساحة التقريبية', style: text.caption),
                      const Spacer(),
                      Text(areaLabel!,
                          style: text.section.copyWith(
                              color: AppColors.heading, height: 1.2)),
                    ],
                  ),
                ),
                if (areaNote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s6),
                    child: Text(areaNote!, style: text.tiny),
                  ),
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
  const _SourceChip({required this.source, this.labelOverride});

  final OmranMeasureSource source;
  final String? labelOverride;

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
      child: Text(labelOverride ?? label,
          style: AppText.of(context).tiny.copyWith(color: fg)),
    );
  }
}

/// رسمة مبسطة للأوضة: مستطيل بحافة العلامة، الطول فوقه والعرض على جنبه،
/// وجواه مكان القطعة. بتتحرك مع الأرقام اللي العميل بيكتبها.
class _RoomPlan extends StatelessWidget {
  const _RoomPlan({required this.lengthLabel, required this.widthLabel});

  final String lengthLabel;
  final String widthLabel;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s12),
      child: Column(
        children: [
          Text(lengthLabel, style: text.tiny),
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: AppSpace.s48 * 2,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    border: Border.all(
                        color: AppColors.primary, width: AppBorder.focus),
                  ),
                  child: Center(
                    child: FractionallySizedBox(
                      widthFactor: 0.44,
                      heightFactor: 0.38,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.tile),
                          border: Border.all(
                              color: AppColors.brass, width: AppBorder.focus),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s6),
              RotatedBox(
                quarterTurns: 1,
                child: Text(widthLabel, style: text.tiny),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
