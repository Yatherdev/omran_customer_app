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
                const SizedBox(height: AppSpace.s8),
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
          const SizedBox(height: AppSpace.s8),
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
          const SizedBox(height: AppSpace.s8),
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
          const SizedBox(height: AppSpace.s8),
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
          const SizedBox(height: AppSpace.s8),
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
          const SizedBox(height: AppSpace.s8),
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

/// سطر مرحلة: الرقم جنب الاسم، والحالة جنبه على نفس السطر — مفيش فراغ
/// في النص بينهم، والباقي على الشمال سايب.
class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage, required this.index, this.onTap});

  final ProductionStage stage;
  final int index;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final current = stage.state == StageState.current;
    final status = _stageStatus(stage);
    return _GridRow(
      index: formatCountAr(index),
      label: stage.title,
      value: status.word,
      valueWidget: status.date == null
          ? null
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: status.word,
                    style: text.label.copyWith(color: AppColors.faint),
                  ),
                  TextSpan(
                    text: ' · ${status.date}',
                    style: text.label.copyWith(
                      color: current ? AppColors.primary : AppColors.body,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.start,
            ),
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

/// سطر واحد: رقم (اختياري) على اليمين، الاسم جنبه، والقيمة جنب الاسم —
/// مش في أقصى الشمال. الصفحة كلها على نفس المحور ده.
class _GridRow extends StatelessWidget {
  const _GridRow({
    required this.label,
    required this.value,
    this.index,
    this.labelStyle,
    this.valueStyle,
    this.valueWidget,
    this.onTap,
  });

  final String label;
  final String value;
  final String? index;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;

  /// بديل القيمة لما تبقى أكتر من كلمة بلونين.
  final Widget? valueWidget;
  final VoidCallback? onTap;

  static const double _indexWidth = 22;
  static const double _labelWidth = 112;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: _indexWidth,
            child: Text(
              index ?? '',
              style: text.label.copyWith(color: AppColors.faint),
            ),
          ),
          const SizedBox(width: AppSpace.s4),
          SizedBox(
            width: _labelWidth,
            child: Text(
              label,
              maxLines: 2,
              style: labelStyle ?? text.bodyLarge.copyWith(color: AppColors.body),
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Flexible(
            child:
                valueWidget ??
                Text(
                  value,
                  textAlign: TextAlign.start,
                  style:
                      valueStyle ?? text.label.copyWith(color: AppColors.faint),
                ),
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

({String word, String? date}) _stageStatus(ProductionStage stage) {
  final happened = formatDateAr(stage.happenedOn);
  final expected = formatDateAr(stage.expectedOn);
  return switch (stage.state) {
    // خلصت: الحالة والتاريخ اللي خلصت فيه.
    StageState.done => (
      word: happened.isEmpty ? stage.stateAr : 'خلصت',
      date: happened.isEmpty ? null : happened,
    ),
    // شغالة دلوقتي: تاريخ الخلاص المتوقع ليها لو الورشة حددته.
    StageState.current => (
      word: 'شغالة دلوقتي',
      date: expected.isEmpty ? null : expected,
    ),
    StageState.skipped => (word: stage.stateAr, date: null),
    // لسه ما بدأتش: الحالة كلمة صغيرة، والتاريخ المتوقع جنبها — معلومة
    // كانت بتتشال قبل كده.
    StageState.next => (
      word: stage.stateAr,
      date: expected.isEmpty ? null : expected,
    ),
  };
}
