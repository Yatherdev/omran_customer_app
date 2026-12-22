import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import 'production_data.dart';

/// «التنفيذ والتسليم» على السلم: المدة، المرحلة اللي شغالة دلوقتي، ملخص
/// الطلب، المراحل (كل واحدة بتفتح صفحتها)، ومحادثة الفني.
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
  });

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
    final recorded = stages
        .where(
          (s) =>
              s.state == StageState.done ||
              s.state == StageState.current ||
              s.state == StageState.skipped,
        )
        .length;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
        // ١) المدة: الرقم اللي العميل بيفهمه، وشريط بيعكس الأيام اللي عدت.
        Container(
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      progressLabel,
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                  ),
                  if (stages.isNotEmpty)
                    Text(
                      'المراحل ${formatCountAr(recorded)} من ${formatCountAr(stages.length)}',
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s3),
              Text(
                progressValue,
                style: text.pageTitle.copyWith(color: AppColors.heading),
              ),
              if (showProgress) ...[
                const SizedBox(height: AppSpace.s10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.stepTrack,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.stepDone,
                    ),
                  ),
                ),
              ],
              if (progressNote != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s6),
                  child: Text(
                    progressNote!,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ),
            ],
          ),
        ),
        // ٢) المرحلة اللي شغالة دلوقتي: مش ممكن تتلخبط مع اللي بعدها.
        if (currentTitle != null) ...[
          const SizedBox(height: AppSpace.s12),
          Container(
            padding: const EdgeInsets.all(AppSpace.s14),
            decoration: BoxDecoration(
              color: AppColors.warmBg,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'شغالين دلوقتي',
                  style: text.caption.copyWith(color: AppColors.warm),
                ),
                const SizedBox(height: AppSpace.s3),
                Text(
                  currentTitle!,
                  style: text.sectionTitle.copyWith(color: AppColors.heading),
                ),
                if (currentSubtitle != null) ...[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    currentSubtitle!,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ],
                if (currentNote != null) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    currentNote!,
                    style: text.body.copyWith(color: AppColors.body),
                  ),
                ],
                if (currentDelayReason != null) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    'سبب التأخير: ${currentDelayReason!}',
                    style: text.caption.copyWith(color: AppColors.danger),
                  ),
                ],
                if (nextLine != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  const Divider(height: 1, color: AppColors.warmBorder),
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    nextLine!,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
        ],
        // ٣) ملخص الطلب — الحاجات اللي العميل بيسأل عنها.
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s14,
              vertical: AppSpace.s4,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.hairline),
              boxShadow: AppShadow.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < facts.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                    decoration: BoxDecoration(
                      border: i == facts.length - 1
                          ? null
                          : const Border(
                              bottom: BorderSide(color: AppColors.dividerSoft),
                            ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            facts[i].$1,
                            style: text.caption.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Flexible(
                          child: Text(
                            facts[i].$2,
                            textAlign: TextAlign.end,
                            style: text.body.copyWith(color: AppColors.heading),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        // ٤) المراحل: كل مرحلة بتفتح صفحتها بصورها وملاحظاتها.
        const SizedBox(height: AppSpace.s12),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s14,
            vertical: AppSpace.s4,
          ),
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
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'المراحل',
                        style: text.sectionTitle.copyWith(
                          color: AppColors.heading,
                        ),
                      ),
                    ),
                    Text(
                      'اضغط على المرحلة تشوف صورها',
                      style: text.caption.copyWith(
                        color: AppColors.quieterText,
                      ),
                    ),
                  ],
                ),
              ),
              for (var i = 0; i < stages.length; i++)
                _StageRow(
                  index: '${i + 1}',
                  stage: stages[i],
                  last: i == stages.length - 1,
                  onTap: onStageTap == null
                      ? null
                      : () => onStageTap!(stages[i]),
                ),
            ],
          ),
        ),
        // ٥) الأفعال: محادثة الفني، والتسليم لما يبقى جاهز.
        const SizedBox(height: AppSpace.s12),
        _ActionRow(
          icon: Icons.chat_bubble_outline,
          label: 'افتح محادثة الفني',
          onTap: onChat,
        ),
        if (onDelivery != null) ...[
          const SizedBox(height: AppSpace.s8),
          _ActionRow(
            icon: Icons.local_shipping_outlined,
            label: 'الاستلام والتقييم',
            onTap: onDelivery!,
            highlighted: true,
          ),
        ],
        if (footNote != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Text(
              footNote!,
              style: text.caption.copyWith(color: AppColors.muted),
            ),
          ),
      ],
    );
  }
}

/// صف فعل واحد في آخر الشاشة: أيقونة، نص، وسهم.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s12),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.accentSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: highlighted ? AppColors.border2 : AppColors.hairline,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: AppSize.iconButton,
              height: AppSize.iconButton,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(color: AppColors.iconSquareBorder),
              ),
              child: Icon(icon, size: AppIconSize.md, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Text(
                label,
                style: AppText.of(context).body.copyWith(color: AppColors.body),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: AppIconSize.md,
              color: AppColors.faint,
            ),
          ],
        ),
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.index,
    required this.stage,
    this.last = false,
    this.onTap,
  });

  final String index;
  final ProductionStage stage;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // سطر الحالة: تاريخ المرحلة لو اتسجلت، وإلا «لسه ما بدأتش» أو «اتخطّت».
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final stateLabel = happened.isNotEmpty
        ? (stage.state == StageState.done ? 'خلصت $happened' : 'بدأت $happened')
        : switch (stage.state) {
            StageState.next =>
              expected.isEmpty ? 'لسه ما بدأتش' : 'المتوقع $expected',
            StageState.skipped => 'اتخطّت',
            _ => null,
          };
    final done = stage.state == StageState.done;
    final current = stage.state == StageState.current;
    final fill = done ? AppColors.stepDone : AppColors.surface;
    final border = done
        ? AppColors.stepDone
        : current
        ? AppColors.primary
        : AppColors.stepTrack;
    final ink = done
        ? AppColors.onPrimary
        : current
        ? AppColors.primary
        : AppColors.disabledText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(
                    bottom: BorderSide(color: AppColors.dividerSoft),
                  ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: Border.all(color: border, width: current ? 2 : 1.5),
                ),
                alignment: Alignment.center,
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: AppIconSize.xs,
                        color: AppColors.onPrimary,
                      )
                    : Text(
                        index,
                        style: text.caption
                            .copyWith(color: AppColors.muted)
                            .copyWith(color: ink),
                      ),
              ),
              const SizedBox(width: AppSpace.s9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stage.title,
                            style: text.body.copyWith(
                              color: AppColors.body,
                              fontWeight: current
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (current)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              'دلوقتي',
                              style: text.caption.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (stateLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          stateLabel,
                          style: text.caption.copyWith(color: AppColors.muted),
                        ),
                      ),
                    if (stage.note != null && stage.note!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          stage.note!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.caption.copyWith(color: AppColors.muted),
                        ),
                      ),
                    if (stage.hasPhotos)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.photo_library_outlined,
                              size: AppIconSize.xs,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSpace.s4),
                            Text(
                              '${formatCountAr(stage.photos.length)} صورة',
                              style: text.caption.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (onTap != null)
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: AppSpace.s4),
                  child: Icon(
                    Icons.chevron_right,
                    size: AppIconSize.md,
                    color: AppColors.faint,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
