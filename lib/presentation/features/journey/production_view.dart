import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import 'production_data.dart';

/// صفحة «التنفيذ والتسليم».
///
/// هيرو بصورة الطلب، وتحته كروت بيضا: المدة، المرحلة الحالية، المراحل،
/// وبيانات الطلب. الغامق في الزرار بس، والباقي دافي وملوّن بلون دالّته.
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
    this.heroImage,
    this.heroBadge,
    this.dayNumber,
    this.totalDays,
  });

  /// صورة الهيرو (أول صورة للمرحلة الحالية). من غيرها بيظهر بديل دافي.
  final Widget? heroImage;

  /// بادج على الصورة: رقم الطلب.
  final String? heroBadge;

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

  /// رقم اليوم لوحده في نص الدايرة.
  String get _ringCenter =>
      dayNumber == null ? progressValue : formatCountAr(dayNumber!);

  /// «من ٣٠» تحت الرقم.
  String? get _ringCaption =>
      totalDays == null ? null : 'من ${formatCountAr(totalDays!)}';

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // على التابلت المحتوى بيتوسّط بعرض مقروء، مش كارت عريض بملء الشاشة.
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.maxWidth > 700
            ? (box.maxWidth - 620) / 2
            : AppSpace.s16;
        return ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            side,
            AppSpace.s12,
            side,
            AppSpace.s32,
          ),
          children: [
            HeroCard(
              image: heroImage,
              label: 'المرحلة الحالية',
              title: currentTitle ?? progressLabel,
              sub: currentSubtitle,
              topTrailing: heroBadge == null || heroBadge!.isEmpty
                  ? null
                  : OnImageBadge(text: heroBadge!),
            ),
            const SizedBox(height: AppSpace.s12),
            // عدّاد الأيام: نقطة الارتكاز البصرية الأولى في الصفحة.
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showProgress) ...[
                    Center(
                      child: DayRing(
                        key: const ValueKey('duration_bar'),
                        value: progress,
                        label: dayNumber == null ? null : 'يوم',
                        center: _ringCenter,
                        caption: _ringCaption,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s14),
                  ] else ...[
                    Center(
                      child: Text(
                        progressValue,
                        style: text.pageTitle.copyWith(
                          color: AppColors.heading,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s6),
                  ],
                  if (progressNote != null && progressNote!.trim().isNotEmpty)
                    Text(
                      progressNote!.trim(),
                      textAlign: TextAlign.center,
                      style: text.label.copyWith(
                        color: AppColors.faint,
                        height: 1.7,
                      ),
                    ),
                ],
              ),
            ),
            if (currentTitle != null) ...[
              const SizedBox(height: AppSpace.s12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const TintedIcon(
                          icon: Icons.handyman_outlined,
                          color: AppColors.amberDeep,
                          tint: AppColors.amberTint,
                        ),
                        const SizedBox(width: AppSpace.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SheetLabel('المرحلة الحالية'),
                              const SizedBox(height: AppSpace.s2),
                              Text(
                                currentTitle!,
                                style: text.pageTitle.copyWith(
                                  color: AppColors.heading,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const StatusBadge(text: 'شغالة دلوقتي'),
                      ],
                    ),
                    if (currentNote != null &&
                        currentNote!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s10),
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
                      const SizedBox(height: AppSpace.s10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const TintedIcon(
                            icon: Icons.schedule_outlined,
                            color: AppColors.error,
                            tint: AppColors.redTint,
                            size: 30,
                          ),
                          const SizedBox(width: AppSpace.s8),
                          Expanded(
                            child: Text(
                              'سبب التأخير: ${currentDelayReason!.trim()}',
                              style: text.label.copyWith(
                                color: AppColors.error,
                                height: 1.7,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (stages.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CardHead(title: 'المراحل'),
                    const SizedBox(height: AppSpace.s10),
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
              const SizedBox(height: AppSpace.s12),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CardHead(title: 'بيانات الطلب'),
                    const SizedBox(height: AppSpace.s8),
                    for (final fact in facts)
                      SheetRow(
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
              height: 54,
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
      },
    );
  }
}

/// سطر مرحلة: أيقونة في دايرة ملوّنة، الاسم، والحالة في بادج بلونها.
class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage, required this.index, this.onTap});

  final ProductionStage stage;
  final int index;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final current = stage.state == StageState.current;
    final (
      IconData icon,
      Color color,
      Color tint,
      String badge,
    ) = switch (stage.state) {
      StageState.done => (
        Icons.check_rounded,
        AppColors.success,
        AppColors.greenTint,
        'خلصت',
      ),
      StageState.current => (
        Icons.handyman_outlined,
        AppColors.amberDeep,
        AppColors.amberTint,
        'شغالة دلوقتي',
      ),
      StageState.skipped => (
        Icons.remove_rounded,
        AppColors.faint,
        AppColors.inputFill,
        stage.stateAr,
      ),
      StageState.next => (
        Icons.schedule_outlined,
        AppColors.muted,
        AppColors.inputFill,
        'لسه ما بدأتش',
      ),
    };
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: SizedBox(
        // ارتفاع ثابت: كل الصفوف على نفس المستوى سواء فيها تاريخ أو لأ.
        // ٥٤ يسيب مساحة لسطر العنوان + سطر التاريخ من غير ما يتقص أي حرف.
        height: 54,
        child: Row(
          children: [
            TintedIcon(icon: icon, color: color, tint: tint, size: 34),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge.copyWith(
                      color: current ? AppColors.heading : AppColors.body,
                      fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (_subLine(stage).isNotEmpty)
                    Text(
                      _subLine(stage),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.label.copyWith(color: AppColors.faint),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            // عمود الشارات: نفس العرض ونفس المحاذاة في كل صف.
            SizedBox(
              width: 126,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusBadge(
                  text: badge,
                  color: color,
                  tint: tint,
                  dot: stage.state == StageState.current,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.row),
      child: row,
    );
  }

  /// سطر تحت اسم المرحلة: تاريخها، مش شارة الحالة.
  static String _subLine(ProductionStage stage) {
    final done = stage.state == StageState.done;
    final date = formatDateAr(done ? stage.happenedOn : stage.expectedOn);
    if (date.isEmpty) return '';
    return done ? date : 'المتوقع $date';
  }
}
