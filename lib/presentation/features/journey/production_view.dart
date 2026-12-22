import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import 'production_data.dart';

/// شكلين لأول صفحة «التنفيذ والتسليم» — نفس البيانات، تركيب مختلف.
/// مفيش كارت غامق في أي منهم؛ الغامق في الزرار بس.
enum ProductionDirection {
  /// (١) شبكة الصفوف: كل حاجة على شبكة واحدة، من غير كروت.
  rows,

  /// (٢) الورقة الواحدة: كارت واحد أبيض، وكل سطر ليبيل وقيمة على نفس الشبكة.
  sheet,
}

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
    this.direction = ProductionDirection.rows,
    this.dayNumber,
    this.totalDays,
  });

  final ProductionDirection direction;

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
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s20,
        AppSpace.s16,
        AppSpace.s20,
        AppSpace.s32,
      ),
      children: [
        if (direction == ProductionDirection.rows)
          _RowsShape(
            progressLabel: progressLabel,
            progressValue: progressValue,
            progress: progress,
            progressNote: progressNote,
            showProgress: showProgress,
            stages: stages,
            currentTitle: currentTitle,
            currentNote: currentNote,
            currentDelayReason: currentDelayReason,
            facts: facts,
            onStageTap: onStageTap,
          )
        else
          _SheetShape(
            progressLabel: progressLabel,
            progressValue: progressValue,
            progress: progress,
            progressNote: progressNote,
            showProgress: showProgress,
            stages: stages,
            currentTitle: currentTitle,
            currentNote: currentNote,
            currentDelayReason: currentDelayReason,
            facts: facts,
            onStageTap: onStageTap,
          ),
        const SizedBox(height: AppSpace.s24),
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
          const SizedBox(height: AppSpace.s12),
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

// ---------------------------------------------------------------------------
// (١) شبكة الصفوف — كل حاجة على نفس المحورين، ومن غير كروت خالص.
// ---------------------------------------------------------------------------

class _RowsShape extends StatelessWidget {
  const _RowsShape({
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    required this.showProgress,
    required this.stages,
    required this.facts,
    this.progressNote,
    this.currentTitle,
    this.currentNote,
    this.currentDelayReason,
    this.onStageTap,
  });

  final String progressLabel;
  final String progressValue;
  final double progress;
  final bool showProgress;
  final String? progressNote;
  final List<ProductionStage> stages;
  final String? currentTitle;
  final String? currentNote;
  final String? currentDelayReason;
  final List<(String, String)> facts;
  final ValueChanged<ProductionStage>? onStageTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          progressLabel,
          style: text.label.copyWith(color: AppColors.faint),
        ),
        const SizedBox(height: AppSpace.s6),
        Text(
          progressValue,
          style: text.display.copyWith(color: AppColors.heading),
        ),
        if (showProgress) ...[
          const SizedBox(height: AppSpace.s12),
          _ThinBar(value: progress),
        ],
        if (progressNote != null) ...[
          const SizedBox(height: AppSpace.s10),
          Text(
            progressNote!,
            style: text.label.copyWith(color: AppColors.faint, height: 1.7),
          ),
        ],
        if (currentTitle != null) ...[
          const SizedBox(height: AppSpace.s28),
          Text(
            'المرحلة الحالية',
            style: text.label.copyWith(color: AppColors.faint),
          ),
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
            const SizedBox(height: AppSpace.s6),
            Text(
              'سبب التأخير: ${currentDelayReason!.trim()}',
              style: text.label.copyWith(
                color: AppColors.danger,
                height: 1.7,
              ),
            ),
          ],
        ],
        const SizedBox(height: AppSpace.s28),
        Text('المراحل', style: text.label.copyWith(color: AppColors.faint)),
        const SizedBox(height: AppSpace.s8),
        for (final stage in stages)
          _GridRow(
            index: stages.indexOf(stage) + 1,
            label: stage.title,
            value: _stageStatus(stage),
            strong: stage.state == StageState.current,
            onTap: onStageTap == null ? null : () => onStageTap!(stage),
          ),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s28),
          Text(
            'بيانات الطلب',
            style: text.label.copyWith(color: AppColors.faint),
          ),
          const SizedBox(height: AppSpace.s8),
          for (final fact in facts)
            _GridRow(label: fact.$1, value: fact.$2),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// (٢) الورقة الواحدة — كارت واحد أبيض، وكل سطر ليبيل وقيمة على نفس الشبكة.
// ---------------------------------------------------------------------------

class _SheetShape extends StatelessWidget {
  const _SheetShape({
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    required this.showProgress,
    required this.stages,
    required this.facts,
    this.progressNote,
    this.currentTitle,
    this.currentNote,
    this.currentDelayReason,
    this.onStageTap,
  });

  final String progressLabel;
  final String progressValue;
  final double progress;
  final bool showProgress;
  final String? progressNote;
  final List<ProductionStage> stages;
  final String? currentTitle;
  final String? currentNote;
  final String? currentDelayReason;
  final List<(String, String)> facts;
  final ValueChanged<ProductionStage>? onStageTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s18,
        AppSpace.s18,
        AppSpace.s18,
        AppSpace.s18,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // سطر المدة: الليبل على اليمين والرقم على الشمال، على نفس خط الأساس.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                progressLabel,
                style: text.label.copyWith(color: AppColors.faint),
              ),
              const Spacer(),
              Text(
                progressValue,
                style: text.display.copyWith(color: AppColors.heading),
              ),
            ],
          ),
          if (showProgress) ...[
            const SizedBox(height: AppSpace.s12),
            _ThinBar(value: progress),
          ],
          if (progressNote != null) ...[
            const SizedBox(height: AppSpace.s10),
            Text(
              progressNote!,
              textAlign: TextAlign.start,
              style: text.label.copyWith(color: AppColors.faint, height: 1.7),
            ),
          ],
          if (currentTitle != null) ...[
            const SizedBox(height: AppSpace.s24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'المرحلة الحالية',
                  style: text.label.copyWith(color: AppColors.faint),
                ),
                const Spacer(),
                Text(
                  currentTitle!,
                  style: text.pageTitle.copyWith(color: AppColors.heading),
                ),
              ],
            ),
            if (currentNote != null && currentNote!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpace.s8),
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
              const SizedBox(height: AppSpace.s6),
              Text(
                'سبب التأخير: ${currentDelayReason!.trim()}',
                style: text.label.copyWith(
                  color: AppColors.danger,
                  height: 1.7,
                ),
              ),
            ],
          ],
          const SizedBox(height: AppSpace.s24),
          for (final stage in stages)
            _GridRow(
              index: stages.indexOf(stage) + 1,
              label: stage.title,
              value: _stageStatus(stage),
              strong: stage.state == StageState.current,
              onTap: onStageTap == null ? null : () => onStageTap!(stage),
            ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s16),
            for (final fact in facts)
              _GridRow(label: fact.$1, value: fact.$2),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// أجزاء مشتركة: صف واحد على الشبكة، وشريط رفيع.
// ---------------------------------------------------------------------------

/// صف واحد: رقم (اختياري) في عمود ثابت، الليبل على اليمين، والقيمة على الشمال
/// على نفس خط الأساس. مفيش خطوط فاصلة — المسافة هي اللي بتفصل.
class _GridRow extends StatelessWidget {
  const _GridRow({
    required this.label,
    required this.value,
    this.index,
    this.strong = false,
    this.onTap,
  });

  final String label;
  final String value;
  final int? index;
  final bool strong;
  final VoidCallback? onTap;

  static const double _indexWidth = 26;
  static const double _valueWidth = 168;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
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
              // عمود الأرقام دايمًا موجود، فالعناوين مصطفة على محور واحد.
              Text(
                index == null ? '' : formatCountAr(index!),
                style: text.label.copyWith(
                  color: strong ? AppColors.primary : AppColors.faint,
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpace.s12),
                child: Text(
                  label,
                  style:
                      (strong ? text.sectionTitle : text.bodyLarge).copyWith(
                        color: strong ? AppColors.heading : AppColors.body,
                      ),
                ),
              ),
              Text(
                value,
                textAlign: TextAlign.start,
                style: text.label.copyWith(
                  color: strong ? AppColors.primary : AppColors.faint,
                ),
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

class _ThinBar extends StatelessWidget {
  const _ThinBar({required this.value});

  final double value;

  static const double _minFill = 18;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final track = constraints.maxWidth;
        final fill = (track * value.clamp(0.0, 1.0)).clamp(
          track < _minFill ? track : _minFill,
          track,
        );
        return SizedBox(
          key: const ValueKey('duration_bar'),
          height: 5,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.hairline,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: fill,
                child: DecoratedBox(
                  key: const ValueKey('duration_fill'),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
