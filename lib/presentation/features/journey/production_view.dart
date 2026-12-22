import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import 'production_data.dart';

/// اتجاهات العرض اللي بنعرضها على المالك قبل ما نختار واحد.
/// كلها بنفس البيانات ونفس السلوك، والفرق في ترتيب الحكاية.
enum ProductionDirection {
  /// الخط الزمني: المراحل هي هيكل الصفحة.
  timeline,

  /// الكارت البطل: شريط تقدم غامق فوق، وبعده كروت مرتبة.
  hero,

  /// شبكة الأيام: الشهر كله باين كخلايا، والمراحل كروت تحته.
  days,

  /// هادي: صفحة نصية، مساحات بيضا، وخطوط رفيعة بدل الكروت.
  calmText,

  /// هادي بهامش: عنوان صغير في الهامش لكل قسم، والمحتوى جنبه.
  calmMargin,
}

/// «التنفيذ والتسليم»: قصة واحدة مقروءة من فوق لتحت —
/// المدة والتقدم، المرحلة اللي شغالة دلوقتي، المراحل (كل واحدة بتفتح صفحتها)،
/// ملخص الطلب، ومحادثة الفني.
///
/// المرحلة الحالية بتتقال في مكان واحد بس (الكارت الكبير). القايمة تحت
/// بتعدّد المراحل بحالتها من غير ما تكرّر نفس الشرح.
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
    this.direction = ProductionDirection.calmText,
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
    final stageChip = stages.isEmpty
        ? null
        : 'المرحلة ${formatCountAr(recorded)} من ${formatCountAr(stages.length)}';

    if (direction == ProductionDirection.calmText) {
      return _CalmTextDirection(
        progressLabel: progressLabel,
        progressValue: progressValue,
        progress: progress,
        progressNote: progressNote,
        showProgress: showProgress,
        stages: stages,
        currentTitle: currentTitle,
        currentSubtitle: currentSubtitle,
        currentNote: currentNote,
        currentDelayReason: currentDelayReason,
        nextLine: nextLine,
        facts: facts,
        onChat: onChat,
        onDelivery: onDelivery,
        onStageTap: onStageTap,
        footNote: footNote,
      );
    }
    if (direction == ProductionDirection.calmMargin) {
      return _CalmMarginDirection(
        progressLabel: progressLabel,
        progressValue: progressValue,
        progress: progress,
        progressNote: progressNote,
        showProgress: showProgress,
        stages: stages,
        currentTitle: currentTitle,
        currentSubtitle: currentSubtitle,
        currentNote: currentNote,
        currentDelayReason: currentDelayReason,
        nextLine: nextLine,
        facts: facts,
        onChat: onChat,
        onDelivery: onDelivery,
        onStageTap: onStageTap,
        footNote: footNote,
      );
    }
    if (direction == ProductionDirection.timeline) {
      return _TimelineDirection(
        progressLabel: progressLabel,
        progressValue: progressValue,
        progress: progress,
        progressNote: progressNote,
        showProgress: showProgress,
        stages: stages,
        stageChip: stageChip,
        currentTitle: currentTitle,
        currentSubtitle: currentSubtitle,
        currentNote: currentNote,
        currentDelayReason: currentDelayReason,
        nextLine: nextLine,
        facts: facts,
        onChat: onChat,
        onDelivery: onDelivery,
        onStageTap: onStageTap,
        footNote: footNote,
      );
    }
    if (direction == ProductionDirection.days) {
      return _DaysDirection(
        progressLabel: progressLabel,
        progressValue: progressValue,
        progress: progress,
        progressNote: progressNote,
        showProgress: showProgress,
        stages: stages,
        stageChip: stageChip,
        currentTitle: currentTitle,
        currentSubtitle: currentSubtitle,
        currentNote: currentNote,
        currentDelayReason: currentDelayReason,
        nextLine: nextLine,
        facts: facts,
        onChat: onChat,
        onDelivery: onDelivery,
        onStageTap: onStageTap,
        footNote: footNote,
        dayNumber: dayNumber,
        totalDays: totalDays,
      );
    }

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s40,
      ),
      children: [
        _ProgressHero(
          label: progressLabel,
          value: progressValue,
          progress: progress,
          showProgress: showProgress,
          note: progressNote,
          stageChip: stageChip,
        ),
        // المرحلة الحالية: المكان الوحيد اللي بيتقال فيه اسمها وشرحها.
        if (currentTitle != null) ...[
          const SizedBox(height: AppSpace.s12),
          _CurrentStageCard(
            title: currentTitle!,
            subtitle: currentSubtitle,
            note: currentNote,
            delayReason: currentDelayReason,
            nextLine: nextLine,
          ),
        ],
        // المراحل: عدّاد وصفوف بتفتح صفحة كل مرحلة.
        if (stages.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Container(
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
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.s14,
                    AppSpace.s12,
                    AppSpace.s14,
                    AppSpace.s8,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'المراحل',
                        style: text.sectionTitle.copyWith(
                          color: AppColors.heading,
                        ),
                      ),
                      const Spacer(),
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
                    // الحالية اتشرحت فوق، فالصف هنا بيعرّفها بس.
                    compact: stages[i].state == StageState.current,
                    last: i == stages.length - 1,
                    onTap: onStageTap == null
                        ? null
                        : () => onStageTap!(stages[i]),
                  ),
              ],
            ),
          ),
        ],
        // ملخص الطلب: الحقائق اللي العميل بيسأل عنها، جنب بعض مش تحت بعض.
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _FactsCard(facts: facts),
        ],
        // الأفعال.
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

/// كارت المدة: رقم واحد كبير، شريط بيورّي الأيام اللي عدت، وسطر واحد
/// بيقول الفاضل وميعاد التسليم — من غير أرقام متناقضة.
class _ProgressHero extends StatelessWidget {
  const _ProgressHero({
    required this.label,
    required this.value,
    required this.progress,
    required this.showProgress,
    this.note,
    this.stageChip,
  });

  final String label;
  final String value;
  final double progress;
  final bool showProgress;
  final String? note;
  final String? stageChip;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    const onDark = Color(0xFFFBF6F0);
    const onDarkMuted = Color(0xFFD9C8B6);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s14,
        AppSpace.s16,
        AppSpace.s16,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5A3E2B), AppColors.primary],
        ),
        boxShadow: AppShadow.cardRaised,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: text.caption.copyWith(color: onDarkMuted)),
              const Spacer(),
              if (stageChip != null)
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.s10,
                    AppSpace.s4,
                    AppSpace.s10,
                    AppSpace.s4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    stageChip!,
                    style: text.caption.copyWith(color: onDark),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            value,
            style: text.pageTitle.copyWith(color: onDark, fontSize: 26),
          ),
          if (showProgress) ...[
            const SizedBox(height: AppSpace.s12),
            Directionality(
              // عربي: الشريط بيتملا من اليمين.
              textDirection: TextDirection.rtl,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: const Color(0x33FFFFFF),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFE7C79B)),
                ),
              ),
            ),
          ],
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: Text(
                note!,
                style: text.caption.copyWith(color: onDarkMuted),
              ),
            ),
        ],
      ),
    );
  }
}

/// المرحلة اللي شغالة دلوقتي — كارت واحد، بارز، فيه كل حاجة عنها.
class _CurrentStageCard extends StatelessWidget {
  const _CurrentStageCard({
    required this.title,
    this.subtitle,
    this.note,
    this.delayReason,
    this.nextLine,
  });

  final String title;
  final String? subtitle;
  final String? note;
  final String? delayReason;
  final String? nextLine;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.warmBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.warmBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.s10,
                  AppSpace.s3,
                  AppSpace.s10,
                  AppSpace.s3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warm,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'شغالين دلوقتي',
                  style: text.caption.copyWith(
                    color: AppColors.warmBg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              if (subtitle != null)
                Expanded(
                  child: Text(
                    subtitle!,
                    textAlign: TextAlign.end,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            title,
            style: text.pageTitle.copyWith(
              color: AppColors.heading,
              fontSize: 22,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: AppSpace.s6),
            Text(note!, style: text.body.copyWith(color: AppColors.body)),
          ],
          if (delayReason != null) ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              'سبب التأخير: $delayReason',
              style: text.caption.copyWith(color: AppColors.danger),
            ),
          ],
          if (nextLine != null) ...[
            const SizedBox(height: AppSpace.s10),
            const Divider(height: 1, color: AppColors.warmBorder),
            const SizedBox(height: AppSpace.s10),
            Row(
              children: [
                const Icon(
                  Icons.arrow_back_ios_new,
                  size: 12,
                  color: AppColors.muted,
                ),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Text(
                    nextLine!,
                    style: text.caption.copyWith(color: AppColors.muted),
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

/// ملخص الطلب في شبكة صغيرة: كل حقيقة في نص عرض الشاشة.
class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < facts.length; i += 2) {
      final left = facts[i];
      final right = i + 1 < facts.length ? facts[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Fact(label: left.$1, value: left.$2),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _Fact(label: right.$1, value: right.$2),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.caption.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpace.s2),
        Text(
          value,
          style: text.body.copyWith(color: AppColors.heading),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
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
    this.compact = false,
    this.onTap,
  });

  final String index;
  final ProductionStage stage;
  final bool last;

  /// المرحلة الحالية: بيعرّفها بس — الشرح مكانه الكارت اللي فوق.
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final isCurrent = stage.state == StageState.current;
    // سطر الحالة: تاريخ المرحلة لو اتسجلت، وإلا «لسه ما بدأتش» أو «اتخطّت».
    final state = formatDateAr(stage.happenedOn).isEmpty
        ? stage.stateAr
        : 'بدأت ${formatDateAr(stage.happenedOn)}';

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.s14,
          AppSpace.s10,
          AppSpace.s14,
          AppSpace.s10,
        ),
        decoration: BoxDecoration(
          color: isCurrent ? AppColors.warmBg : Colors.transparent,
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.dividerSoft)),
        ),
        child: Row(
          children: [
            Container(
              width: AppSpace.s24,
              height: AppSpace.s24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCurrent ? AppColors.warm : AppColors.cardTop,
                border: Border.all(
                  color: isCurrent ? AppColors.warm : AppColors.hairline,
                ),
              ),
              child: Text(
                index,
                style: text.caption.copyWith(
                  color: isCurrent ? AppColors.warmBg : AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.title,
                    style: text.body.copyWith(
                      color: AppColors.heading,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (!compact || isCurrent)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s2),
                      child: Text(
                        state,
                        style: text.caption.copyWith(
                          color: isCurrent ? AppColors.warm : AppColors.muted,
                        ),
                      ),
                    ),
                  if (!compact && stage.note != null && stage.note!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s2),
                      child: Text(
                        stage.note!,
                        style: text.caption.copyWith(color: AppColors.faint),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            if (stage.isOpenable) ...[
              const SizedBox(width: AppSpace.s8),
              if (stage.hasPhotos)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpace.s6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.photo_library_outlined,
                        size: 14,
                        color: AppColors.faint,
                      ),
                      const SizedBox(width: AppSpace.s3),
                      Text(
                        formatCountAr(stage.photos.length),
                        style: text.caption.copyWith(color: AppColors.faint),
                      ),
                    ],
                  ),
                ),
              const Icon(
                Icons.chevron_right,
                size: AppIconSize.md,
                color: AppColors.faint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// اتجاه أ: الخط الزمني — المراحل هي هيكل الصفحة، والحكاية ماشية من فوق لتحت.
// ---------------------------------------------------------------------------

class _TimelineDirection extends StatelessWidget {
  const _TimelineDirection({
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    required this.showProgress,
    required this.stages,
    required this.onChat,
    this.progressNote,
    this.stageChip,
    this.currentTitle,
    this.currentSubtitle,
    this.currentNote,
    this.currentDelayReason,
    this.nextLine,
    this.facts = const <(String, String)>[],
    this.onDelivery,
    this.onStageTap,
    this.footNote,
  });

  final String progressLabel;
  final String progressValue;
  final double progress;
  final bool showProgress;
  final String? progressNote;
  final String? stageChip;
  final List<ProductionStage> stages;
  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;
  final String? nextLine;
  final List<(String, String)> facts;
  final VoidCallback onChat;
  final VoidCallback? onDelivery;
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s40,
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
              Row(
                children: [
                  Text(
                    progressLabel,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                  const Spacer(),
                  if (stageChip != null)
                    Text(
                      stageChip!,
                      style: text.caption.copyWith(color: AppColors.faint),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                progressValue,
                style: text.pageTitle.copyWith(
                  color: AppColors.heading,
                  fontSize: 26,
                ),
              ),
              if (showProgress) ...[
                const SizedBox(height: AppSpace.s10),
                Directionality(
                  // عربي: الشريط بيتملا من اليمين.
                  textDirection: TextDirection.rtl,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: AppColors.stepTrack,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.stepDone,
                      ),
                    ),
                  ),
                ),
              ],
              if (progressNote != null) ...[
                const SizedBox(height: AppSpace.s8),
                Text(
                  progressNote!,
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s14),
        for (var i = 0; i < stages.length; i++)
          _TimelineRow(
            stage: stages[i],
            last: i == stages.length - 1,
            onTap: onStageTap == null ? null : () => onStageTap!(stages[i]),
          ),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s14),
          _FactsCard(facts: facts),
        ],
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

/// صف واحد في الخط الزمني: نقطة على الخط، والعنوان، وحالته، وشرحه لو شغال.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.stage, required this.last, this.onTap});

  final ProductionStage stage;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final isCurrent = stage.state == StageState.current;
    final isDone = stage.state == StageState.done;
    final state = formatDateAr(stage.happenedOn).isEmpty
        ? stage.stateAr
        : 'بدأت ${formatDateAr(stage.happenedOn)}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // العمود اللي فيه النقطة والخط.
          SizedBox(
            width: AppSpace.s28,
            child: Column(
              children: [
                const SizedBox(height: AppSpace.s14),
                Container(
                  width: AppSpace.s16,
                  height: AppSpace.s16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCurrent
                        ? AppColors.warm
                        : isDone
                        ? AppColors.stepDone
                        : AppColors.surface,
                    border: Border.all(
                      color: isCurrent
                          ? AppColors.warm
                          : isDone
                          ? AppColors.stepDone
                          : AppColors.hairline,
                      width: 2,
                    ),
                  ),
                  child: isDone
                      ? const Icon(
                          Icons.check,
                          size: 9,
                          color: AppColors.surface,
                        )
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isDone || isCurrent
                          ? AppColors.stepDone.withValues(alpha: 0.55)
                          : AppColors.hairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              child: Container(
                margin: const EdgeInsets.only(bottom: AppSpace.s12),
                padding: const EdgeInsets.all(AppSpace.s14),
                decoration: BoxDecoration(
                  color: isCurrent ? AppColors.warmBg : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(
                    color: isCurrent
                        ? AppColors.warmBorder
                        : AppColors.hairline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stage.title,
                            style: text.sectionTitle.copyWith(
                              color: AppColors.heading,
                              fontSize: 17,
                            ),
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
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      state,
                      style: text.caption.copyWith(
                        color: isCurrent ? AppColors.warm : AppColors.muted,
                      ),
                    ),
                    if (isCurrent &&
                        stage.note != null &&
                        stage.note!.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s6),
                      Text(
                        stage.note!,
                        style: text.body.copyWith(color: AppColors.body),
                      ),
                    ],
                    if (stage.hasPhotos) ...[
                      const SizedBox(height: AppSpace.s8),
                      Row(
                        children: [
                          const Icon(
                            Icons.photo_library_outlined,
                            size: 14,
                            color: AppColors.faint,
                          ),
                          const SizedBox(width: AppSpace.s4),
                          Text(
                            '${formatCountAr(stage.photos.length)} صورة',
                            style: text.caption.copyWith(
                              color: AppColors.faint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// اتجاه ج: شبكة الأيام — الشهر كله باين، والمراحل كروت تحته.
// ---------------------------------------------------------------------------

class _DaysDirection extends StatelessWidget {
  const _DaysDirection({
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    required this.showProgress,
    required this.stages,
    required this.onChat,
    this.progressNote,
    this.stageChip,
    this.currentTitle,
    this.currentSubtitle,
    this.currentNote,
    this.currentDelayReason,
    this.nextLine,
    this.facts = const <(String, String)>[],
    this.onDelivery,
    this.onStageTap,
    this.footNote,
    this.dayNumber,
    this.totalDays,
  });

  final String progressLabel;
  final String progressValue;
  final double progress;
  final bool showProgress;
  final String? progressNote;
  final String? stageChip;
  final List<ProductionStage> stages;
  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;
  final String? nextLine;
  final List<(String, String)> facts;
  final VoidCallback onChat;
  final VoidCallback? onDelivery;
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;
  final int? dayNumber;
  final int? totalDays;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final total = totalDays ?? 0;
    final day = dayNumber ?? 0;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s40,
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
              Row(
                children: [
                  Text(
                    progressLabel,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                  const Spacer(),
                  if (stageChip != null)
                    Text(
                      stageChip!,
                      style: text.caption.copyWith(color: AppColors.faint),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                progressValue,
                style: text.pageTitle.copyWith(
                  color: AppColors.heading,
                  fontSize: 26,
                ),
              ),
              if (showProgress && total > 0) ...[
                const SizedBox(height: AppSpace.s12),
                Directionality(
                  // عربي: يوم ١ على اليمين.
                  textDirection: TextDirection.rtl,
                  child: _DaysGrid(total: total, day: day),
                ),
              ],
              if (progressNote != null) ...[
                const SizedBox(height: AppSpace.s10),
                Text(
                  progressNote!,
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        for (var i = 0; i < stages.length; i++) ...[
          _StageCardRow(
            index: '${i + 1}',
            stage: stages[i],
            note: stages[i].state == StageState.current ? currentNote : null,
            nextLine: stages[i].state == StageState.current ? nextLine : null,
            onTap: onStageTap == null ? null : () => onStageTap!(stages[i]),
          ),
          if (i != stages.length - 1) const SizedBox(height: AppSpace.s8),
        ],
        if (facts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _FactsCard(facts: facts),
        ],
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

/// شبكة أيام المدة: كل يوم مربع، اللي عدّى مليان، والنهاردة محدد.
class _DaysGrid extends StatelessWidget {
  const _DaysGrid({required this.total, required this.day});

  final int total;
  final int day;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    const perRow = 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var row = 0; row * perRow < total; row++)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : AppSpace.s6),
            child: Row(
              children: [
                for (var col = 0; col < perRow; col++)
                  Builder(
                    builder: (context) {
                      final n = row * perRow + col + 1;
                      if (n > total) {
                        return const Expanded(child: SizedBox.shrink());
                      }
                      final passed = n < day;
                      final today = n == day;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: AppSpace.s3,
                          ),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: passed
                                    ? AppColors.stepDone
                                    : today
                                    ? AppColors.warmBg
                                    : AppColors.cardTop,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: today
                                      ? AppColors.warm
                                      : AppColors.hairline,
                                  width: today ? 1.5 : 1,
                                ),
                              ),
                              child: today
                                  ? Text(
                                      formatCountAr(n),
                                      style: text.caption.copyWith(
                                        color: AppColors.warm,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 9,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// كارت مرحلة في اتجاه الشبكة: رقم، عنوان، حالة، وصور — كله قابل للضغط.
class _StageCardRow extends StatelessWidget {
  const _StageCardRow({
    required this.index,
    required this.stage,
    this.onTap,
    this.note,
    this.nextLine,
  });

  final String index;
  final ProductionStage stage;
  final VoidCallback? onTap;
  final String? note;
  final String? nextLine;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final isCurrent = stage.state == StageState.current;
    final state = formatDateAr(stage.happenedOn).isEmpty
        ? stage.stateAr
        : 'بدأت ${formatDateAr(stage.happenedOn)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: isCurrent ? AppColors.warmBorder : AppColors.hairline,
          ),
          boxShadow: AppShadow.card,
        ),
        child: Row(
          children: [
            Container(
              width: AppSpace.s28,
              height: AppSpace.s28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCurrent ? AppColors.warm : AppColors.cardTop,
                border: Border.all(
                  color: isCurrent ? AppColors.warm : AppColors.hairline,
                ),
              ),
              child: Text(
                index,
                style: text.caption.copyWith(
                  color: isCurrent ? AppColors.warmBg : AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.title,
                    style: text.body.copyWith(
                      color: AppColors.heading,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    state,
                    style: text.caption.copyWith(
                      color: isCurrent ? AppColors.warm : AppColors.muted,
                    ),
                  ),
                  if (note != null && note!.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s6),
                    Text(
                      note!,
                      style: text.body.copyWith(color: AppColors.body),
                    ),
                  ],
                  if (nextLine != null) ...[
                    const SizedBox(height: AppSpace.s6),
                    Text(
                      nextLine!,
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ],
              ),
            ),
            if (stage.hasPhotos)
              Row(
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 14,
                    color: AppColors.faint,
                  ),
                  const SizedBox(width: AppSpace.s3),
                  Text(
                    formatCountAr(stage.photos.length),
                    style: text.caption.copyWith(color: AppColors.faint),
                  ),
                ],
              ),
            const SizedBox(width: AppSpace.s6),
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

// ---------------------------------------------------------------------------
// اتجاه هادي (د): صفحة نصية — مساحة بيضا، خطوط رفيعة، وبراون واحد.
// ---------------------------------------------------------------------------

const _calmPad = AppSpace.s24;

/// خط العرض الكبير: Amiri (نسخ كلاسيكي) — مربوط في التطبيق ومحمّل في التستات.
const _displayFamily = 'Amiri';

TextStyle _calmDisplay(BuildContext context, {double size = 34}) =>
    AppText.of(context).pageTitle.copyWith(
      fontFamily: _displayFamily,
      fontSize: size,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: AppColors.heading,
    );

TextStyle _calmTitle(BuildContext context, {double size = 25}) =>
    AppText.of(context).sectionTitle.copyWith(
      fontFamily: _displayFamily,
      fontSize: size,
      height: 1.6,
      fontWeight: FontWeight.w700,
      color: AppColors.heading,
    );

/// ليبل صغير فوق كل قيمة — نفس المقاس والمكان في كل الصفحة.
TextStyle _calmLabel(BuildContext context) => AppText.of(
  context,
).caption.copyWith(fontSize: 11.5, height: 1.7, color: AppColors.faint);

/// قيمة: بني غامق، مش رمادي.
TextStyle _calmValue(BuildContext context) => AppText.of(
  context,
).body.copyWith(fontSize: 14, height: 1.9, color: AppColors.heading);

/// خط فاصل رفيع بدل حدود الكروت.
Widget _rule() => Container(height: 1, color: AppColors.dividerSoft);

class _CalmTextDirection extends StatelessWidget {
  const _CalmTextDirection({
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    required this.showProgress,
    required this.stages,
    required this.onChat,
    this.progressNote,
    this.currentTitle,
    this.currentSubtitle,
    this.currentNote,
    this.currentDelayReason,
    this.nextLine,
    this.facts = const <(String, String)>[],
    this.onDelivery,
    this.onStageTap,
    this.footNote,
  });

  final String progressLabel;
  final String progressValue;
  final double progress;
  final bool showProgress;
  final String? progressNote;
  final List<ProductionStage> stages;
  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;
  final String? nextLine;
  final List<(String, String)> facts;
  final VoidCallback onChat;
  final VoidCallback? onDelivery;
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        _calmPad,
        AppSpace.s16,
        _calmPad,
        AppSpace.s48,
      ),
      children: [
        Text(progressLabel, style: _calmLabel(context)),
        const SizedBox(height: AppSpace.s6),
        Text(progressValue, style: _calmDisplay(context)),
        if (showProgress) ...[
          const SizedBox(height: AppSpace.s12),
          _CalmProgress(value: progress),
        ],
        if (progressNote != null) ...[
          const SizedBox(height: AppSpace.s12),
          Text(
            progressNote!,
            style: text.caption.copyWith(color: AppColors.muted, height: 1.6),
          ),
        ],
        const SizedBox(height: AppSpace.s24),
        _rule(),
        const SizedBox(height: AppSpace.s20),
        if (currentTitle != null) ...[
          Text(currentTitle!, style: _calmTitle(context)),
          if (currentSubtitle != null) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              currentSubtitle!,
              style: text.caption.copyWith(color: AppColors.faint),
            ),
          ],
          if (currentNote != null && currentNote!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s10),
            Text(
              currentNote!,
              style: text.body.copyWith(color: AppColors.body, height: 1.7),
            ),
          ],
          if (currentDelayReason != null) ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              'سبب التأخير: $currentDelayReason',
              style: text.caption.copyWith(color: AppColors.danger),
            ),
          ],
          if (nextLine != null) ...[
            const SizedBox(height: AppSpace.s10),
            Text(
              nextLine!,
              style: text.caption.copyWith(color: AppColors.faint),
            ),
          ],
          const SizedBox(height: AppSpace.s20),
          _rule(),
        ],
        const SizedBox(height: AppSpace.s8),
        for (var i = 0; i < stages.length; i++) ...[
          _CalmStageRow(
            stage: stages[i],
            onTap: onStageTap == null ? null : () => onStageTap!(stages[i]),
          ),
          if (i != stages.length - 1) _rule(),
        ],
        const SizedBox(height: AppSpace.s20),
        if (facts.isNotEmpty) ...[
          _rule(),
          const SizedBox(height: AppSpace.s16),
          _CalmFacts(facts: facts),
          const SizedBox(height: AppSpace.s16),
        ],
        _rule(),
        const SizedBox(height: AppSpace.s8),
        _CalmAction(
          icon: Icons.chat_bubble_outline,
          label: 'محادثة الفني',
          onTap: onChat,
        ),
        if (onDelivery != null)
          _CalmAction(
            icon: Icons.local_shipping_outlined,
            label: 'الاستلام والتقييم',
            onTap: onDelivery!,
            accent: true,
          ),
        if (footNote != null) ...[
          const SizedBox(height: AppSpace.s8),
          Text(footNote!, style: text.caption.copyWith(color: AppColors.faint)),
        ],
      ],
    );
  }
}

/// صف مرحلة بلا صندوق: اسم، حالة، وسهم — والخط الفاصل بينه وبين اللي بعده.
class _CalmStageRow extends StatelessWidget {
  const _CalmStageRow({required this.stage, this.onTap});

  final ProductionStage stage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final isCurrent = stage.state == StageState.current;
    final state = formatDateAr(stage.happenedOn).isEmpty
        ? stage.stateAr
        : 'بدأت ${formatDateAr(stage.happenedOn)}';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.title,
                    style: text.body.copyWith(
                      color: AppColors.heading,
                      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  Text(
                    state,
                    style: text.caption.copyWith(
                      color: isCurrent ? AppColors.primary : AppColors.faint,
                    ),
                  ),
                ],
              ),
            ),
            if (stage.hasPhotos)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpace.s8),
                child: Text(
                  '${formatCountAr(stage.photos.length)} صورة',
                  style: text.caption.copyWith(color: AppColors.faint),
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

/// الحقائق كسطرين هادين، مش شبكة.
class _CalmFacts extends StatelessWidget {
  const _CalmFacts({required this.facts});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    // شبكة عمودين: نفس مكان الليبل والقيمة في كل خلية.
    final rows = <Widget>[];
    for (var i = 0; i < facts.length; i += 2) {
      final a = facts[i];
      final b = i + 1 < facts.length ? facts[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpace.s10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.$1, style: _calmLabel(context)),
                    const SizedBox(height: AppSpace.s2),
                    Text(a.$2, style: _calmValue(context)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s16),
              Expanded(
                child: b == null
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.$1, style: _calmLabel(context)),
                          const SizedBox(height: AppSpace.s2),
                          Text(b.$2, style: _calmValue(context)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }
}

/// فعل واحد كنص وسهم، بدون كارت.
class _CalmAction extends StatelessWidget {
  const _CalmAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
        child: Row(
          children: [
            Icon(
              icon,
              size: AppIconSize.sm,
              color: accent ? AppColors.primary : AppColors.muted,
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Text(
                label,
                style: text.body.copyWith(
                  color: accent ? AppColors.primary : AppColors.body,
                  fontWeight: accent ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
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

// ---------------------------------------------------------------------------
// اتجاه هادي (هـ): نفس الهدوء، بهامش فيه عنوان صغير لكل قسم.
// ---------------------------------------------------------------------------

class _CalmMarginDirection extends StatelessWidget {
  const _CalmMarginDirection({
    required this.progressLabel,
    required this.progressValue,
    required this.progress,
    required this.showProgress,
    required this.stages,
    required this.onChat,
    this.progressNote,
    this.currentTitle,
    this.currentSubtitle,
    this.currentNote,
    this.currentDelayReason,
    this.nextLine,
    this.facts = const <(String, String)>[],
    this.onDelivery,
    this.onStageTap,
    this.footNote,
  });

  final String progressLabel;
  final String progressValue;
  final double progress;
  final bool showProgress;
  final String? progressNote;
  final List<ProductionStage> stages;
  final String? currentTitle;
  final String? currentSubtitle;
  final String? currentNote;
  final String? currentDelayReason;
  final String? nextLine;
  final List<(String, String)> facts;
  final VoidCallback onChat;
  final VoidCallback? onDelivery;
  final ValueChanged<ProductionStage>? onStageTap;
  final String? footNote;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);

    Widget block(String label, Widget child) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: text.caption.copyWith(color: AppColors.faint),
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(child: child),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        _calmPad,
        AppSpace.s20,
        _calmPad,
        AppSpace.s48,
      ),
      children: [
        Text(progressValue, style: _calmDisplay(context)),
        if (showProgress) ...[
          const SizedBox(height: AppSpace.s12),
          _CalmProgress(value: progress),
        ],
        if (progressNote != null) ...[
          const SizedBox(height: AppSpace.s12),
          Text(
            progressNote!,
            style: text.caption.copyWith(color: AppColors.muted, height: 1.6),
          ),
        ],
        if (currentTitle != null)
          block(
            'الحالية',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(currentTitle!, style: _calmTitle(context)),
                if (currentSubtitle != null) ...[
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    currentSubtitle!,
                    style: text.caption.copyWith(color: AppColors.faint),
                  ),
                ],
                if (currentNote != null && currentNote!.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    currentNote!,
                    style: text.body.copyWith(
                      color: AppColors.body,
                      height: 1.7,
                    ),
                  ),
                ],
                if (currentDelayReason != null) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    'سبب التأخير: $currentDelayReason',
                    style: text.caption.copyWith(color: AppColors.danger),
                  ),
                ],
                if (nextLine != null) ...[
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    nextLine!,
                    style: text.caption.copyWith(color: AppColors.faint),
                  ),
                ],
              ],
            ),
          ),
        block(
          'المراحل',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < stages.length; i++) ...[
                _CalmStageRow(
                  stage: stages[i],
                  onTap: onStageTap == null
                      ? null
                      : () => onStageTap!(stages[i]),
                ),
                if (i != stages.length - 1) _rule(),
              ],
            ],
          ),
        ),
        if (facts.isNotEmpty) block('الطلب', _CalmFacts(facts: facts)),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s20),
          child: _rule(),
        ),
        _CalmAction(
          icon: Icons.chat_bubble_outline,
          label: 'محادثة الفني',
          onTap: onChat,
        ),
        if (onDelivery != null)
          _CalmAction(
            icon: Icons.local_shipping_outlined,
            label: 'الاستلام والتقييم',
            onTap: onDelivery!,
            accent: true,
          ),
        if (footNote != null) ...[
          const SizedBox(height: AppSpace.s8),
          Text(footNote!, style: text.caption.copyWith(color: AppColors.faint)),
        ],
      ],
    );
  }
}

/// شريط تقدم رفيع وحاد الطرفين — عنصر واحد، مش عنصرين.
class _CalmProgress extends StatelessWidget {
  const _CalmProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          // أول يوم: الجزء المليان ليه حد أدنى باين، والأرقام فوق هي الحقيقة.
          value: value.clamp(0.03, 1.0),
          minHeight: 4,
          backgroundColor: AppColors.hairline,
          valueColor: const AlwaysStoppedAnimation(AppColors.primary),
        ),
      ),
    );
  }
}
