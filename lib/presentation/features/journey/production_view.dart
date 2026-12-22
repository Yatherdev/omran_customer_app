import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/surface_card.dart';
import 'production_data.dart';

/// صفحة «التنفيذ والتسليم».
///
/// أرضية كريمية وكروت بيضا: المدة، المرحلة الحالية، المراحل، وبيانات الطلب.
/// الغامق في الزرار والشريط بس — مفيش بلوك غامق في الصفحة.
class ProductionView extends StatelessWidget {
  const ProductionView({
    super.key,
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    this.progressNote,
    this.showProgress = true,
    required this.stages,
    required this.onChat,
    this.onDelivery,
    this.currentTitle,
    this.currentSubtitle,
    this.currentNote,
    this.currentDelayReason,
    this.nextLine,
    this.facts = const <(String, String)>[],
    this.onStageTap,
    this.footNote,
    this.dayNumber,
    this.totalDays,
  });

  /// رقم اليوم الحالي من المدة (يوم ١ = أول يوم)، وعدد أيام المدة.
  final int? dayNumber;
  final int? totalDays;

  final String progressLabel;
  final String progressValue;

  /// من ٠ لـ١.
  final double progress;
  final String? progressNote;

  /// الطلب المتسلّم مبيتعرضش له شريط مدة — بيسيب مكانه لسطر «اتسلّم في …».
  final bool showProgress;
  final List<ProductionStage> stages;
  final VoidCallback onChat;

  /// بيظهر بس لما الطلب يبقى جاهز للتسليم.
  final VoidCallback? onDelivery;

  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;
  final String? nextLine;

  /// ملخص الطلب: رقم الطلب، بداية التنفيذ، التسليم المتوقع، المهندس.
  final List<(String, String)> facts;

  /// الضغط على مرحلة بيفتح صفحتها (صورها وملاحظاتها).
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s14,
        AppSpace.s16,
        AppSpace.s32,
      ),
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetLabel(progressLabel),
              const SizedBox(height: AppSpace.s6),
              Text(
                progressValue,
                style: text.display.copyWith(color: AppColors.heading),
              ),
              if (showProgress) ...[
                const SizedBox(height: AppSpace.s14),
                ThinBar(
                  key: const ValueKey('duration_bar'),
                  value: progress,
                  fillKey: const ValueKey('duration_fill'),
                ),
              ],
              if (progressNote != null && progressNote!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpace.s10),
                Text(
                  progressNote!.trim(),
                  style: text.label.copyWith(
                    color: AppColors.faint,
                    height: 1.7,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (currentTitle != null) ...[
          const SizedBox(height: AppSpace.s10),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetLabel('المرحلة الحالية'),
                const SizedBox(height: AppSpace.s6),
                Text(
                  currentTitle!,
                  style: text.pageTitle.copyWith(color: AppColors.heading),
                ),
                if (currentNote != null && currentNote!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    currentNote!.trim(),
                    style: text.bodyLarge.copyWith(
                      color: AppColors.body,
                      height: 1.8,
                    ),
                  ),
                ],
                if (currentDelayReason != null &&
                    currentDelayReason!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    'سبب التأخير: ${currentDelayReason!.trim()}',
                    style: text.label.copyWith(
                      color: AppColors.danger,
                      height: 1.7,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (stages.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s10),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CardHead(title: 'المراحل'),
                const SizedBox(height: AppSpace.s8),
                for (var i = 0; i < stages.length; i++)
                  _StageRow(
                    stage: stages[i],
                    index: i + 1,
                    onTap: onStageTap == null
                        ? null
                        : () => onStageTap!(stages[i]),
                  ),
              ],
            ),
          ),
        ],
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s10),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CardHead(title: 'بيانات الطلب'),
                const SizedBox(height: AppSpace.s8),
                for (final fact in facts)
                  _GridRow(
                    label: fact.$1,
                    value: fact.$2,
                    labelStyle: text.label.copyWith(color: AppColors.faint),
                    valueStyle: text.bodyLarge.copyWith(
                      color: AppColors.heading,
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.s16),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: onChat,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            icon: const Icon(
              Icons.chat_bubble_outline,
              size: AppIconSize.base,
              color: AppColors.onPrimary,
            ),
            label: Text(
              'افتح محادثة الفني',
              style: AppText.of(
                context,
              ).button.copyWith(color: AppColors.onPrimary),
            ),
          ),
        ),
        if (onDelivery != null) ...[
          const SizedBox(height: AppSpace.s10),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: onDelivery,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.hairline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              icon: const Icon(
                Icons.local_shipping_outlined,
                size: AppIconSize.base,
                color: AppColors.heading,
              ),
              label: Text(
                'الاستلام والتقييم',
                style: AppText.of(
                  context,
                ).button.copyWith(color: AppColors.heading),
              ),
            ),
          ),
        ],
        if (footNote != null) ...[
          const SizedBox(height: AppSpace.s10),
          Text(
            footNote!,
            textAlign: TextAlign.center,
            style: AppText.of(
              context,
            ).label.copyWith(color: AppColors.faint),
          ),
        ],
      ],
    );
  }
}

/// سطر مرحلة: رقم في عمود ثابت على اليمين، الاسم، والحالة على الشمال.
class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage, required this.index, this.onTap});

  final ProductionStage stage;
  final int index;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final current = stage.state == StageState.current;
    return _GridRow(
      index: formatCountAr(index),
      label: stage.title,
      value: _stageStatus(stage),
      onTap: onTap,
      labelStyle: text.bodyLarge.copyWith(
        color: current ? AppColors.heading : AppColors.body,
        fontWeight: current ? FontWeight.w600 : FontWeight.w400,
      ),
      valueStyle: text.label.copyWith(
        color: current ? AppColors.primary : AppColors.faint,
      ),
    );
  }
}

/// سطر واحد على شبكة الصفحة: عمود رقم ثابت، الليبل على اليمين، والقيمة في
/// عمود ثابت على الشمال — كل القيَم بتبدأ من نفس الإكس في كل الكروت.
class _GridRow extends StatelessWidget {
  const _GridRow({
    required this.label,
    required this.value,
    this.index,
    this.labelStyle,
    this.valueStyle,
    this.onTap,
  });

  final String label;
  final String value;
  final String? index;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final VoidCallback? onTap;

  static const double _indexWidth = 26;
  static const double _valueWidth = 168;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Table(
        textBaseline: TextBaseline.alphabetic,
        columnWidths: const <int, TableColumnWidth>{
          0: FixedColumnWidth(_indexWidth),
          1: FlexColumnWidth(),
          2: FixedColumnWidth(_valueWidth),
        },
        children: [
          TableRow(
            children: [
              Text(
                index ?? '',
                style: text.label.copyWith(color: AppColors.faint),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpace.s12),
                child: Text(
                  label,
                  style: labelStyle ?? text.bodyLarge.copyWith(
                    color: AppColors.body,
                  ),
                ),
              ),
              Text(
                value,
                textAlign: TextAlign.start,
                style: valueStyle ?? text.label.copyWith(color: AppColors.faint),
              ),
            ],
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.row),
      child: row,
    );
  }
}

String _stageStatus(ProductionStage stage) {
  final happened = formatDateAr(stage.happenedOn);
  final expected = formatDateAr(stage.expectedOn);
  return switch (stage.state) {
    StageState.done => happened.isEmpty ? stage.stateAr : 'خلصت $happened',
    StageState.current => 'شغالة دلوقتي',
    StageState.skipped => stage.stateAr,
    StageState.next => expected.isEmpty ? stage.stateAr : 'المتوقع $expected',
  };
}
