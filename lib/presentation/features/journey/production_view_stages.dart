part of 'production_view.dart';

/// كارت المرحلة الحالية: الرقم والاسم، البداية، ملاحظة الورشة، وسطر المهندس.
class _CurrentStageCard extends StatelessWidget {
  const _CurrentStageCard({
    required this.stages,
    required this.currentTitle,
    required this.progressLabel,
    required this.onStageTap,
    this.note,
    this.delayReason,
    this.meta,
  });

  final List<ProductionStage> stages;
  final String currentTitle;
  final String progressLabel;
  final ValueChanged<ProductionStage>? onStageTap;
  final String? note;
  final String? delayReason;
  final String? meta;

  ProductionStage? get _stage {
    for (final stage in stages) {
      if (stage.state == StageState.current) return stage;
    }
    return null;
  }

  /// «١. التصنيع» — رقم المرحلة واسمها.
  String _headline(AppFormats formats) {
    final stage = _stage;
    if (stage == null) return currentTitle;
    return '${formats.digits(stages.indexOf(stage) + 1)}. $currentTitle';
  }

  String? _startedOn(AppFormats formats) {
    final date = formats.date(_stage?.happenedOn);
    return date.isEmpty ? null : date;
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final formats = AppFormats.of(AppLocalizations.of(context).localeName);
    final stage = _stage;
    final noteText = (note ?? '').trim();
    final delayText = (delayReason ?? '').trim();
    final metaText = (meta ?? '').trim();
    final startedOn = _startedOn(formats);
    return SurfaceCard(
      onTap: onStageTap == null || stage == null
          ? null
          : () => onStageTap!(stage),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetLabel(AppLocalizations.of(context).prodCurrentStage),
          const SizedBox(height: AppSpace.s4),
          Text(
            _headline(formats),
            style: text.sectionTitle.copyWith(color: AppColors.heading),
          ),
          if (startedOn != null) ...[
            const SizedBox(height: AppSpace.s4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                AppLocalizations.of(context).prodStartedOn(startedOn),
                maxLines: 1,
                style: text.caption.copyWith(color: AppColors.faint),
              ),
            ),
          ],
          if (noteText.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s12),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: AppSpace.s12),
            SheetLabel(AppLocalizations.of(context).prodWorkshopNote),
            const SizedBox(height: AppSpace.s6),
            Text(noteText, style: text.body.copyWith(color: AppColors.body)),
          ],
          if (delayText.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TintedIcon(
                  icon: Icons.schedule_outlined,
                  color: AppColors.error,
                  tint: AppColors.redTint,
                  size: _kDelayIconSize,
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).prodDelayReason(delayText),
                    style: text.body.copyWith(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ],
          if (metaText.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            Text(
              metaText,
              style: text.caption.copyWith(color: AppColors.faint),
            ),
          ],
        ],
      ),
    );
  }
}

/// «مراحل المشروع»: عنوان القسم والخط الزمني.
class _StagesSection extends StatelessWidget {
  const _StagesSection({required this.stages, this.onStageTap});

  final List<ProductionStage> stages;
  final ValueChanged<ProductionStage>? onStageTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppLocalizations.of(context).prodProjectStages,
          style: AppText.of(
            context,
          ).sectionTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.s12),
        _Timeline(stages: stages, onStageTap: onStageTap),
      ],
    );
  }
}

/// الخط الزمني الرأسي: رقم المرحلة في دايرة، وخط باهت ورا الدواير.
///
/// كل صف بعرض الصفحة وبنفس الحشو الداخلي، فالدايرة والمحتوى على عمود واحد.
/// المرحلة الحالية بس هي اللي بتاخد كارت أبيض بنفس حواف وظل باقي الكروت.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.stages, this.onStageTap});

  final List<ProductionStage> stages;
  final ValueChanged<ProductionStage>? onStageTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // الخط من نص أول دايرة لنص آخر دايرة، ورا الكارت فمابيظهرش تحته.
        if (stages.length > 1)
          PositionedDirectional(
            start: AppSpace.s16 + _kLineInsetX,
            top: AppSpace.s12 + _kLineInsetY,
            bottom: AppSpace.s12 + _kLineInsetY,
            child: Container(width: _kLineWidth, color: AppColors.hairline),
          ),
        Column(
          children: [
            for (var i = 0; i < stages.length; i++)
              _TimelineRow(
                stage: stages[i],
                index: i + 1,
                onTap: onStageTap == null ? null : () => onStageTap!(stages[i]),
              ),
          ],
        ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.stage, required this.index, this.onTap});

  final ProductionStage stage;
  final int index;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isCurrent = stage.state == StageState.current;
    final content = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s12,
      ),
      decoration: isCurrent
          ? BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(SurfaceCard.radius),
              boxShadow: AppShadow.cardRaised,
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TimelineDot(stage: stage, index: index),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s4),
              child: Row(
                children: [
                  Expanded(child: _StageLine(stage: stage)),
                  if (stage.hasPhotos) ...[
                    const SizedBox(width: AppSpace.s8),
                    _PhotosBadge(count: stage.photos.length),
                  ],
                  if (isCurrent)
                    const Icon(
                      Icons.chevron_left,
                      size: _kChevronSize,
                      color: AppColors.faint,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SurfaceCard.radius),
      child: content,
    );
  }
}

/// دايرة رقم المرحلة: الحالية بحواف فاتحة وظل، واللي خلصت بلون مليان.
class _TimelineDot extends StatelessWidget {
  const _TimelineDot({required this.stage, required this.index});

  final ProductionStage stage;
  final int index;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final isCurrent = stage.state == StageState.current;
    final isDone = stage.state == StageState.done;
    final filled = isCurrent || isDone;
    return Container(
      width: _kDotSize,
      height: _kDotSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: filled
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.ctaTop, AppColors.ctaBottom],
              )
            : null,
        color: filled ? null : AppColors.inputFill,
        border: filled
            ? Border.all(
                color: isCurrent ? AppColors.accentSoft : AppColors.ctaTop,
                width: isCurrent ? _kDotBorderCurrent : _kDotBorder,
              )
            : Border.all(color: AppColors.hairline, width: _kDotBorder),
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(
                    alpha: _kDotShadowOpacity,
                  ),
                  blurRadius: AppShadow.cardRaised.first.blurRadius,
                  offset: AppShadow.cardRaised.first.offset,
                ),
              ]
            : null,
      ),
      child: Text(
        AppFormats.of(AppLocalizations.of(context).localeName).digits(index),
        style: text.cardTitle.copyWith(
          color: filled ? AppColors.onAccent : AppColors.faint,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// اسم المرحلة وتاريخها: «خلصت …»، «المتوقع …»، «اتخطّت»، أو «لم تبدأ بعد».
class _StageLine extends StatelessWidget {
  const _StageLine({required this.stage});

  final ProductionStage stage;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final isCurrent = stage.state == StageState.current;
    final isDone = stage.state == StageState.done;
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
    final startedOn = f.date(stage.happenedOn);
    final expectedOn = f.date(stage.expectedOn);
    final secondary = text.caption.copyWith(color: AppColors.faint);

    // «بدأت …» موجودة في كارت المرحلة الحالية، فالعقدة بتقول المتوقع بس.
    final Widget? detail = switch (stage.state) {
      StageState.done when startedOn.isNotEmpty => Text(
        AppLocalizations.of(context).prodStageDoneOn(startedOn),
        style: secondary,
      ),
      StageState.current when expectedOn.isNotEmpty => Text(
        AppLocalizations.of(context).prodExpectedOn(expectedOn),
        style: secondary,
      ),
      StageState.current => null,
      StageState.skipped => Text(AppLocalizations.of(context).stageSkipped, style: secondary),
      _ => Text(AppLocalizations.of(context).prodNotStartedYet, style: secondary),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stageTitleFor(AppLocalizations.of(context), stage.key),
          style: text.body.copyWith(
            color: isCurrent || isDone ? AppColors.heading : AppColors.body,
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        if (detail != null) detail,
      ],
    );
  }
}

/// شارة عدد صور المرحلة.
class _PhotosBadge extends StatelessWidget {
  const _PhotosBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.s8,
        vertical: AppSpace.s3,
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: _kPhotosBadgeIconSize,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpace.s4),
          Text(
            AppLocalizations.of(context).countProdStagePhotos(
                count, AppFormats.of(AppLocalizations.of(context).localeName)),
            style: AppText.of(context).caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
