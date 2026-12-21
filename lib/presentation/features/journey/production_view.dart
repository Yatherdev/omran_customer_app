import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// مرحلة في التنفيذ.
class OmranStage {
  const OmranStage({
    required this.title,
    required this.state,
    this.note,
    this.dateLabel,
    this.photos = const <ImageProvider>[],
  });

  final String title;

  /// done / current / next / skipped
  final String state;
  final String? note;

  /// تاريخ المرحلة زي ما الورشة سجلته: «خلص ١٤ ديسمبر ٢٠٢٦» أو «بدأ ١٨ ديسمبر».
  final String? dateLabel;

  /// صور المرحلة من الورشة. بتتعرض شبكة ٣ أعمدة تحت اسم المرحلة.
  final List<ImageProvider> photos;
}

/// «التنفيذ والتسليم» على السلم: تقدم، مراحل (بصورها وتاريخها)، ومحادثة الفني.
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
    this.footNote,
  });

  final String progressLabel;
  final String progressValue;

  /// من ٠ لـ١.
  final double progress;
  final String? progressNote;

  /// الطلب المتسلّم مبيتعرضش له شريط مدة — بيسيب مكانه لسطر «اتسلّم في …».
  final bool showProgress;
  final List<OmranStage> stages;
  final VoidCallback onChat;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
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
              Text(progressLabel, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpace.s3),
              Text(progressValue,
                  style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading)),
              if (showProgress) ...[
                const SizedBox(height: AppSpace.s8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.stepTrack,
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.stepDone),
                  ),
                ),
              ],
              if (progressNote != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s6),
                  child: Text(progressNote!,
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                ),
            ],
          ),
        ),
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
                child: Text('المراحل', style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
              ),
              for (var i = 0; i < stages.length; i++)
                _StageRow(
                  index: '${i + 1}',
                  stage: stages[i],
                  last: i == stages.length - 1,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        InkWell(
          onTap: onChat,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.hairline),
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
                  child: const Icon(Icons.chat_bubble_outline,
                      size: AppIconSize.md, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpace.s10),
                Expanded(
                  child: Text('افتح محادثة الفني',
                      style: AppText.of(context).body.copyWith(color: AppColors.body)),
                ),
                // في RTL السهم بيتقلب لوحده، فـchevron_right بيطلع شايل لليسار.
                const Icon(Icons.chevron_right,
                    size: AppIconSize.md, color: AppColors.faint),
              ],
            ),
          ),
        ),
        if (footNote != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Text(footNote!, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
          ),
      ],
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.index, required this.stage, this.last = false});

  final String index;
  final OmranStage stage;
  final bool last;

  @override
  Widget build(BuildContext context) {
    // المرحلة اللي لسه ما بدأتش بتقول «لسه ما بدأ» بدل ما تسيب سطر فاضي.
    final stateLabel = stage.dateLabel ??
        switch (stage.state) {
          'next' => 'لسه ما بدأ',
          'skipped' => 'اتخطّت',
          _ => null,
        };
    final done = stage.state == 'done';
    final current = stage.state == 'current';
    final fill = done
        ? AppColors.stepDone
        : AppColors.surface;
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.dividerSoft)),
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
                ? Icon(Icons.check_rounded,
                    size: AppIconSize.xs, color: AppColors.onPrimary)
                : Text(index,
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: ink)),
          ),
          const SizedBox(width: AppSpace.s9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stage.title,
                    style: AppText.of(context).body.copyWith(color: AppColors.body)),
                if (stateLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(stateLabel, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                  ),
                if (stage.note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(stage.note!,
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                  ),
                if (stage.photos.isNotEmpty) _StagePhotos(stage.photos),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شبكة صور المرحلة: ٣ أعمدة، مربعات، نفس زوايا الصور في باقي الشاشات.
class _StagePhotos extends StatelessWidget {
  const _StagePhotos(this.photos);

  final List<ImageProvider> photos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s8),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: AppSpace.s6,
        crossAxisSpacing: AppSpace.s6,
        children: [
          for (final p in photos)
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.row),
              child: Image(image: p, fit: BoxFit.cover),
            ),
        ],
      ),
    );
  }
}
