import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import 'production_data.dart';

/// «التنفيذ والتسليم»: أربع كتل بس —
/// المدة والتقدم، المرحلة اللي شغالة دلوقتي، المراحل، وملخص الطلب.
///
/// المرحلة الحالية بتتقال في مكان واحد (كارت الحالة). قايمة المراحل بتعدّد
/// المراحل بترتيبها وبحالتها من غير ما تكرر الشرح، والتواريخ مكانها الملخص.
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

  /// المرحلة اللي شغالة دلوقتي: عنوانها، تاريخها، ملاحظة الورشة، وسبب
  /// التأخير لو فيه.
  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;

  /// «بعدها: التشطيب — المتوقع ٥ يناير».
  final String? nextLine;

  /// ملخص الطلب: رقم الطلب، بداية التنفيذ، التسليم المتوقع، المهندس.
  final List<(String, String)> facts;

  /// الضغط على مرحلة بيفتح صفحتها (صورها وملاحظاتها).
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final hasCurrent = currentTitle != null && currentTitle!.trim().isNotEmpty;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s8,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
        _DurationCard(
          label: progressLabel,
          value: progressValue,
          progress: progress,
          showProgress: showProgress,
          note: progressNote,
        ),
        if (hasCurrent) ...[
          const SizedBox(height: AppSpace.s12),
          _CurrentCard(
            title: currentTitle!,
            subtitle: currentSubtitle,
            note: currentNote,
            delayReason: currentDelayReason,
          ),
        ],
        if (stages.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _StagesCard(
            stages: stages,
            currentTitle: hasCurrent ? currentTitle : null,
            onStageTap: onStageTap,
          ),
        ],
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _FactsCard(facts: facts),
        ],
        const SizedBox(height: AppSpace.s16),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: onChat,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.hairline),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            icon: const Icon(
              Icons.chat_bubble_outline,
              size: AppIconSize.md,
              color: AppColors.heading,
            ),
            label: Text(
              'افتح محادثة الفني',
              style: text.button.copyWith(color: AppColors.heading),
            ),
          ),
        ),
        if (onDelivery != null) ...[
          const SizedBox(height: AppSpace.s10),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: onDelivery,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              icon: const Icon(
                Icons.local_shipping_outlined,
                size: AppIconSize.md,
                color: AppColors.onPrimary,
              ),
              label: Text(
                'الاستلام والتقييم',
                style: text.button.copyWith(color: AppColors.onPrimary),
              ),
            ),
          ),
        ],
        if (footNote != null) ...[
          const SizedBox(height: AppSpace.s10),
          Text(
            footNote!,
            textAlign: TextAlign.center,
            style: text.label.copyWith(color: AppColors.faint),
          ),
        ],
      ],
    );
  }
}

const double _cardRadius = 20;

/// كارت المدة: الرقم الكبير هو أول حاجة العين تشوفها، وتحته الشريط وسطر واحد.
class _DurationCard extends StatelessWidget {
  const _DurationCard({
    required this.label,
    required this.value,
    required this.progress,
    required this.showProgress,
    this.note,
  });

  final String label;
  final String value;
  final double progress;
  final bool showProgress;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final soft = AppColors.onAccent.withValues(alpha: 0.72);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s14,
        AppSpace.s16,
        AppSpace.s16,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.label.copyWith(color: soft)),
          const SizedBox(height: AppSpace.s4),
          Text(
            value,
            style: text.display.copyWith(color: AppColors.onPrimary),
          ),
          if (showProgress) ...[
            const SizedBox(height: AppSpace.s14),
            _DurationBar(value: progress),
          ],
          if (note != null) ...[
            const SizedBox(height: AppSpace.s12),
            Text(note!, style: text.label.copyWith(color: soft, height: 1.6)),
          ],
        ],
      ),
    );
  }
}

/// شريط رفيع على الكارت الغامق. أول يوم: حد أدنى باين، والأرقام فوق هي الحقيقة.
class _DurationBar extends StatelessWidget {
  const _DurationBar({required this.value});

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
          height: 6,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.onAccent.withValues(alpha: 0.24),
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
                    color: AppColors.onAccent,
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

/// كارت المرحلة الحالية: حالة، اسم، وملاحظة الورشة. مفيش تواريخ هنا —
/// مكانها الملخص تحت، فمفيش سطر بيتكرر.
class _CurrentCard extends StatelessWidget {
  const _CurrentCard({
    required this.title,
    this.subtitle,
    this.note,
    this.delayReason,
  });

  final String title;
  final String? subtitle;
  final String? note;
  final String? delayReason;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المرحلة الحالية',
            style: text.label.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(title, style: text.pageTitle.copyWith(color: AppColors.heading)),
          if (note != null && note!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            Text(
              note!,
              style: text.bodyLarge.copyWith(
                color: AppColors.body,
                height: 1.8,
              ),
            ),
          ],
          if (delayReason != null && delayReason!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpace.s8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: AppIconSize.md,
                  color: AppColors.danger,
                ),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Text(
                    'سبب التأخير: ${delayReason!.trim()}',
                    style: text.label.copyWith(
                      color: AppColors.danger,
                      height: 1.7,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// كارت المراحل: أرقام، حالة قصيرة، وتاريخ المتوقع. كل سطر بيفتح مرحلته.
class _StagesCard extends StatelessWidget {
  const _StagesCard({
    required this.stages,
    this.currentTitle,
    this.onStageTap,
  });

  final List<ProductionStage> stages;
  final String? currentTitle;
  final ValueChanged<ProductionStage>? onStageTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.s16,
              AppSpace.s12,
              AppSpace.s16,
              AppSpace.s4,
            ),
            child: Text(
              'المراحل',
              style: text.sectionTitle.copyWith(color: AppColors.heading),
            ),
          ),
          for (var i = 0; i < stages.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.s16),
                child: Divider(height: 1, color: AppColors.dividerSoft),
              ),
            _StageRow(
              stage: stages[i],
              number: i + 1,
              onTap: onStageTap == null
                  ? null
                  : () => onStageTap!(stages[i]),
            ),
          ],
          const SizedBox(height: AppSpace.s4),
        ],
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.stage,
    required this.number,
    this.onTap,
  });

  final ProductionStage stage;
  final int number;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final now = stage.state == StageState.current;
    final done = stage.state == StageState.done;
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final status = switch (stage.state) {
      StageState.done => happened.isEmpty ? stage.stateAr : 'خلصت $happened',
      StageState.current => 'شغالة دلوقتي',
      StageState.skipped => stage.stateAr,
      StageState.next =>
        expected.isEmpty ? stage.stateAr : 'المتوقع $expected',
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_cardRadius),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.s16,
          AppSpace.s10,
          AppSpace.s16,
          AppSpace.s10,
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: now || done ? AppColors.primary : AppColors.page,
                shape: BoxShape.circle,
                border: Border.all(
                  color: now || done ? AppColors.primary : AppColors.hairline,
                ),
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.onPrimary,
                    )
                  : Text(
                      formatCountAr(number),
                      style: text.label.copyWith(
                        color: now ? AppColors.onPrimary : AppColors.faint,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.title,
                    style: (now ? text.sectionTitle : text.bodyLarge)
                        .copyWith(
                          color: now ? AppColors.heading : AppColors.body,
                        ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    status,
                    style: text.label.copyWith(
                      color: now ? AppColors.primary : AppColors.faint,
                    ),
                  ),
                ],
              ),
            ),
            if (stage.hasPhotos)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpace.s8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: AppIconSize.sm,
                      color: AppColors.faint,
                    ),
                    const SizedBox(width: AppSpace.s4),
                    Text(
                      formatCountAr(stage.photos.length),
                      style: text.label.copyWith(color: AppColors.faint),
                    ),
                  ],
                ),
              ),
            if (stage.isOpenable)
              const Icon(
                Icons.chevron_left,
                size: AppIconSize.md,
                color: AppColors.faint,
              ),
          ],
        ),
      ),
    );
  }
}

/// ملخص الطلب: ليبيل صغير فوق القيمة، عمودين في كل سطر.
class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.facts});
  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < facts.length; i += 2) {
      final a = facts[i];
      final b = i + 1 < facts.length ? facts[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Fact(label: a.$1, value: a.$2, alignStart: true),
              ),
              if (b != null)
                Expanded(
                  child: _Fact(label: b.$1, value: b.$2, alignStart: false),
                )
              else
                const Spacer(),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    required this.alignStart,
  });

  final String label;
  final String value;
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: alignStart
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(label, style: text.label.copyWith(color: AppColors.faint)),
        const SizedBox(height: AppSpace.s3),
        Text(
          value,
          textAlign: alignStart ? TextAlign.start : TextAlign.end,
          style: text.bodyLarge.copyWith(color: AppColors.heading),
        ),
      ],
    );
  }
}
