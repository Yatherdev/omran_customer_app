import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import 'production_data.dart';

/// اتجاهات العرض اللي بنعرضها على المالك قبل ما نختار واحد.
/// كلها بنفس البيانات ونفس السلوك، والفرق في ترتيب الحكاية.
enum ProductionDirection {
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
}
// ---------------------------------------------------------------------------
// اتجاه أ: الخط الزمني — المراحل هي هيكل الصفحة، والحكاية ماشية من فوق لتحت.
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// اتجاه ج: شبكة الأيام — الشهر كله باين، والمراحل كروت تحته.
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// اتجاه هادي (د): صفحة نصية — مساحة بيضا، خطوط رفيعة، وبراون واحد.
// ---------------------------------------------------------------------------

const _calmPad = AppSpace.s24;

TextStyle _calmDisplay(BuildContext context) =>
    AppText.of(context).display.copyWith(color: AppColors.heading);

TextStyle _calmTitle(BuildContext context) =>
    AppText.of(context).displaySmall.copyWith(color: AppColors.heading);

/// ليبل صغير فوق كل قيمة — نفس المقاس والمكان في كل الصفحة.
TextStyle _calmLabel(BuildContext context) =>
    AppText.of(context).caption.copyWith(color: AppColors.faint);

/// عنوان قسم في اتجاه الهامش: أصغر من العنوان الرئيسي، ومش بينافسه.
TextStyle _calmGutter(BuildContext context) => AppText.of(context).caption
    .copyWith(color: AppColors.faint, fontSize: 11, letterSpacing: 0.4);

/// اسم المرحلة الحالية في اتجاه الهامش — نفس مقاس باقي المحتوى، مش عنوان كبير.
TextStyle _calmSectionTitle(BuildContext context) => AppText.of(context).body
    .copyWith(
      color: AppColors.heading,
      fontWeight: FontWeight.w600,
      fontSize: 17,
      height: 1.6,
    );

/// المرحلة الحالية بتتعرض لوحدها فوق، فالقايمة مبتعرضهاش تاني.
List<ProductionStage> _listedStages(List<ProductionStage> stages) => [
  for (final s in stages)
    if (s.state != StageState.current) s,
];

/// قيمة: بني غامق، مش رمادي.
TextStyle _calmValue(BuildContext context) =>
    AppText.of(context).body.copyWith(color: AppColors.heading, height: 1.9);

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
    final listedStages = _listedStages(stages);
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
          const SizedBox(height: AppSpace.s20),
          _rule(),
        ],
        if (listedStages.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          Text('المراحل الجاية', style: _calmLabel(context)),
          const SizedBox(height: AppSpace.s2),
          for (var i = 0; i < listedStages.length; i++) ...[
            _CalmStageRow(
              stage: listedStages[i],
              onTap: onStageTap == null
                  ? null
                  : () => onStageTap!(listedStages[i]),
            ),
            if (i != listedStages.length - 1) _rule(),
          ],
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
    // المرحلة الحالية بتتعرض فوق بتفاصيلها، فالسطر ده بيقول حالة الباقي بس —
    // خلصت في كذا، أو المتوقع كذا — من غير ما يكرر اللي فوق.
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final state = switch (stage.state) {
      StageState.done => happened.isEmpty ? stage.stateAr : 'خلصت $happened',
      StageState.current => stage.stateAr,
      StageState.skipped => stage.stateAr,
      StageState.next => expected.isEmpty ? stage.stateAr : 'المتوقع $expected',
    };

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
    final listedStages = _listedStages(stages);

    // الليبل في الهامش اليمين، ومحاذى بالأساس (baseline) لأول سطر في القسم
    // عشان يقعد معاه بالظبط، مش يطفو في النص.
    Widget block(String label, Widget child) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: _calmGutter(context)),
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
        if (currentTitle != null)
          block(
            'المرحلة الحالية',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(currentTitle!, style: _calmSectionTitle(context)),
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
              ],
            ),
          ),
        if (listedStages.isNotEmpty)
          block(
            'المراحل الجاية',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < listedStages.length; i++) ...[
                  _CalmStageRow(
                    stage: listedStages[i],
                    onTap: onStageTap == null
                        ? null
                        : () => onStageTap!(listedStages[i]),
                  ),
                  if (i != listedStages.length - 1) _rule(),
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
///
/// أول أيام الطلب النسبة صغيرة جدًا (٣٪ مثلًا)، فالشريط من غير حد أدنى بيبان
/// كخربشة مقطوعة. الحد الأدنى ده بيخليه يبان كبداية حقيقية، والأرقام فوق هي الحقيقة.
class _CalmProgress extends StatelessWidget {
  const _CalmProgress({required this.value});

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
          height: 4,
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
