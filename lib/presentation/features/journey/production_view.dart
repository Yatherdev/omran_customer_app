import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import 'production_data.dart';

// مقاسات الصفحة في مكان واحد.
const double _kMaxContentWidth = 620;
const double _kTabletBreakpoint = 700;
const double _kRingSize = 160;
const double _kRingBlockHeight = 168;
const double _kDelayIconSize = 30;
const double _kDeliveryButtonHeight = 52;
const double _kNoteLineHeight = 1.85;
const double _kDelayTextLineHeight = 1.7;

// الخط الزمني: الدواير والخط.
const double _kDotSize = 32;
const double _kDotBorder = 1.5;
const double _kDotBorderCurrent = 2.5;
const double _kDotShadowBlur = 12;
const double _kDotShadowOpacity = 0.28;
const Offset _kDotShadowOffset = Offset(0, 4);
const double _kLineWidth = 2;
const double _kLineInsetX = 15;
const double _kLineInsetY = 16;
const double _kRowCardBlur = 18;
const Offset _kRowCardShadowOffset = Offset(0, 6);
const double _kChevronSize = 18;
const double _kPhotosBadgeIconSize = 13;

// الكارد الزجاجي.
const double _kGlassAccentMix = 0.12;
const double _kGlassOpacity = 0.9;
const double _kGlassSheenOpacity = 0.07;
const double _kGlassBlur = 14;
const Offset _kGlassShadowOffset = Offset(0, 4);

/// صفحة «التنفيذ والتسليم».
///
/// من فوق: عدّاد المدة، كارت المرحلة الحالية، الخط الزمني للمراحل، والزرار.
/// الغامق في الزرار بس، والباقي دافي وملوّن بلون دالّته.
class ProductionView extends StatelessWidget {
  const ProductionView({
    super.key,
    required this.progressLabel,
    this.daysLeft,
    this.deliveryDate,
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
    this.currentMeta,
    this.onStageTap,
    this.footNote,
    this.heroImage,
    this.heroBadge,
    this.dayNumber,
    this.totalDays,
  });

  /// صورة الهيرو. صفحة التنفيذ مابتعرضهاش دلوقتي، ومكان الصورة صفحة المرحلة.
  final Widget? heroImage;

  /// بادج على الصورة: رقم الطلب.
  final String? heroBadge;

  final int? dayNumber;
  final int? totalDays;

  /// «٢٩ يوم» — كارد «فاضل» جنب الدايرة.
  final String? daysLeft;

  /// «٢١ يناير ٢٠٢٧» — كارد «التسليم المتوقع» جنب الدايرة.
  final String? deliveryDate;

  final String progressLabel;
  final String progressValue;

  /// من ٠ لـ١.
  final double progress;
  final String? progressNote;

  /// الطلب المتسلّم مبيتعرضش له عدّاد مدة — بيسيب مكانه لسطر «اتسلّم في …».
  final bool showProgress;
  final List<ProductionStage> stages;
  final VoidCallback onChat;

  /// بيظهر بس لما الطلب يبقى جاهز للتسليم.
  final VoidCallback? onDelivery;

  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;

  /// سطر باهت جوه كارت المرحلة الحالية: مهندس التنفيذ وساعاته.
  final String? currentMeta;

  /// الضغط على مرحلة بيفتح صفحتها (صورها وملاحظاتها).
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxWidth > _kTabletBreakpoint
            ? (box.maxWidth - _kMaxContentWidth) / 2
            : AppSpace.s16;
        return ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            side,
            AppSpace.s12,
            side,
            AppSpace.s32,
          ),
          children: [
            if (showProgress) ...[
              const SizedBox(height: AppSpace.s12),
              _DurationBlock(
                progress: progress,
                dayNumber: dayNumber,
                totalDays: totalDays,
                daysLeft: daysLeft,
                deliveryDate: deliveryDate,
                progressValue: progressValue,
              ),
            ] else
              _DeliveredHeadline(
                value: progressValue,
                note: progressNote,
              ),
            if (currentTitle != null) ...[
              const SizedBox(height: AppSpace.s12),
              _CurrentStageCard(
                stages: stages,
                currentTitle: currentTitle!,
                progressLabel: progressLabel,
                note: currentNote,
                delayReason: currentDelayReason,
                meta: currentMeta,
                onStageTap: onStageTap,
              ),
            ],
            if (stages.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s24),
              _StagesSection(stages: stages, onStageTap: onStageTap),
            ],
            const SizedBox(height: AppSpace.s20),
            AmberGradientButton(
              label: 'تواصل مع المشرف الفني',
              onPressed: onChat,
            ),
            if (onDelivery != null) ...[
              const SizedBox(height: AppSpace.s10),
              _DeliveryAction(onPressed: onDelivery!),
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
      },
    );
  }
}

/// عدّاد المدة: الدايرة على الشمال، وعلى اليمين كاردين زجاجيين بنفس الحجم.
class _DurationBlock extends StatelessWidget {
  const _DurationBlock({
    required this.progress,
    required this.progressValue,
    this.dayNumber,
    this.totalDays,
    this.daysLeft,
    this.deliveryDate,
  });

  final double progress;
  final String progressValue;
  final int? dayNumber;
  final int? totalDays;
  final String? daysLeft;
  final String? deliveryDate;

  bool get _hasDaysLeft => (daysLeft ?? '').trim().isNotEmpty;
  bool get _hasDeliveryDate => (deliveryDate ?? '').trim().isNotEmpty;

  String get _centerText =>
      dayNumber == null ? progressValue : formatCountAr(dayNumber!);

  String? get _captionText =>
      totalDays == null ? null : 'من ${formatCountAr(totalDays!)}';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kRingBlockHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_hasDaysLeft)
                  Expanded(
                    child: _GlassStat(
                      label: 'فاضل',
                      value: daysLeft!.trim(),
                    ),
                  ),
                if (_hasDaysLeft && _hasDeliveryDate)
                  const SizedBox(height: AppSpace.s12),
                if (_hasDeliveryDate)
                  Expanded(
                    child: _GlassStat(
                      label: 'التسليم المتوقع',
                      value: deliveryDate!.trim(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          SizedBox(
            width: _kRingSize,
            child: Center(
              child: DayRing(
                key: const ValueKey('duration_bar'),
                value: progress,
                label: dayNumber == null ? null : 'يوم',
                center: _centerText,
                caption: _captionText,
                size: _kRingSize,
                countTo: dayNumber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// سطر الطلب المتسلّم: القيمة، وتحتها الملاحظة.
class _DeliveredHeadline extends StatelessWidget {
  const _DeliveredHeadline({required this.value, this.note});

  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final noteText = (note ?? '').trim();
    return Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: text.numeral.copyWith(color: AppColors.heading),
        ),
        if (noteText.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s6),
          Text(
            noteText,
            textAlign: TextAlign.center,
            style: text.label.copyWith(color: AppColors.faint),
          ),
        ],
      ],
    );
  }
}

/// كارد زجاجي كريمي: أغمق من الصفحة بدرجتين، بشفافية خفيفة ولمعة من فوق.
class _GlassStat extends StatelessWidget {
  const _GlassStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final base =
        Color.lerp(AppColors.canvas, AppColors.accent, _kGlassAccentMix)!
            .withValues(alpha: _kGlassOpacity);
    final sheen =
        Color.alphaBlend(
          AppColors.white.withValues(alpha: _kGlassSheenOpacity),
          base,
        ).withValues(alpha: _kGlassOpacity);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s10,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topCenter,
          end: AlignmentDirectional.bottomCenter,
          colors: [sheen, base],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline.withValues(alpha: 0.9)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardLift,
            blurRadius: _kGlassBlur,
            offset: _kGlassShadowOffset,
          ),
        ],
      ),
      // المحتوى بيصغر بدل ما يفيض لما الخط يتكبّر.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.label.copyWith(color: AppColors.faint)),
            const SizedBox(height: AppSpace.s4),
            Text(
              value,
              maxLines: 1,
              style: text.pageTitle.copyWith(color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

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
  String get _headline {
    final stage = _stage;
    if (stage == null) return currentTitle;
    return '${formatCountAr(stages.indexOf(stage) + 1)}. $currentTitle';
  }

  String? get _startedOn {
    final date = formatDateAr(_stage?.happenedOn);
    return date.isEmpty ? null : date;
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final stage = _stage;
    final noteText = (note ?? '').trim();
    final delayText = (delayReason ?? '').trim();
    final metaText = (meta ?? '').trim();
    final startedOn = _startedOn;
    return SurfaceCard(
      onTap: onStageTap == null || stage == null
          ? null
          : () => onStageTap!(stage),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetLabel('المرحلة الحالية'),
          const SizedBox(height: AppSpace.s4),
          Text(
            _headline,
            style: text.pageTitle.copyWith(color: AppColors.heading),
          ),
          if (startedOn != null) ...[
            const SizedBox(height: AppSpace.s4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'بدأت $startedOn',
                maxLines: 1,
                style: text.label.copyWith(color: AppColors.faint),
              ),
            ),
          ],
          if (noteText.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s12),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: AppSpace.s12),
            const SheetLabel('ملاحظة الورشة'),
            const SizedBox(height: AppSpace.s6),
            Text(
              noteText,
              style: text.bodyLarge.copyWith(
                color: AppColors.body,
                height: _kNoteLineHeight,
              ),
            ),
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
                    'سبب التأخير: $delayText',
                    style: text.label.copyWith(
                      color: AppColors.error,
                      height: _kDelayTextLineHeight,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (metaText.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            Text(
              metaText,
              style: text.label.copyWith(color: AppColors.faint),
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
          'مراحل المشروع',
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

/// «الاستلام والتقييم» — بيظهر بس لما الطلب يبقى جاهز للتسليم.
class _DeliveryAction extends StatelessWidget {
  const _DeliveryAction({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kDeliveryButtonHeight,
      child: OutlinedButton.icon(
        onPressed: onPressed,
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
          style: AppText.of(context).button.copyWith(color: AppColors.heading),
        ),
      ),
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
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardLift,
                  blurRadius: _kRowCardBlur,
                  offset: _kRowCardShadowOffset,
                ),
              ],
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
                  blurRadius: _kDotShadowBlur,
                  offset: _kDotShadowOffset,
                ),
              ]
            : null,
      ),
      child: Text(
        formatCountAr(index),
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
    final startedOn = formatDateAr(stage.happenedOn);
    final expectedOn = formatDateAr(stage.expectedOn);
    final secondary = text.label.copyWith(color: AppColors.faint);

    // «بدأت …» موجودة في كارت المرحلة الحالية، فالعقدة بتقول المتوقع بس.
    final Widget? detail = switch (stage.state) {
      StageState.done when startedOn.isNotEmpty => Text(
        'خلصت $startedOn',
        style: secondary,
      ),
      StageState.current when expectedOn.isNotEmpty => Text(
        'المتوقع $expectedOn',
        style: secondary,
      ),
      StageState.current => null,
      StageState.skipped => Text('اتخطّت', style: secondary),
      _ => Text('لم تبدأ بعد', style: secondary),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stage.title,
          style: text.bodyLarge.copyWith(
            color: isCurrent || isDone ? AppColors.heading : AppColors.body,
            fontWeight: FontWeight.w500,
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
          const SizedBox(width: 4),
          Text(
            '${formatCountAr(count)} صورة',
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
