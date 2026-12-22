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

  /// «فاضل ٢٩ يوم» — جنب الدايرة على اليمين.
  final String? daysLeft;

  /// «٢١ يناير ٢٠٢٧» — جنب الدايرة على الشمال.
  final String? deliveryDate;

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

  ProductionStage? get _currentStage {
    for (final s in stages) {
      if (s.state == StageState.current) return s;
    }
    return null;
  }

  /// «المرحلة الأولى / التصنيع» جوه الدايرة.
  String? get _ringFooter {
    if (currentTitle == null) return null;
    return '$_stageOrdinal\n$currentTitle';
  }

  String get _stageOrdinal {
    final i = _currentStage == null ? -1 : stages.indexOf(_currentStage!);
    if (i < 0) return 'المرحلة الحالية';
    const names = ['الأولى', 'التانية', 'التالتة', 'الرابعة', 'الخامسة'];
    final word = i < names.length ? names[i] : formatCountAr(i + 1);
    return 'المرحلة $word';
  }

  /// «١. التصنيع» — رقم المرحلة واسمها.
  String get _currentHeadline {
    final i = _currentStage == null ? -1 : stages.indexOf(_currentStage!);
    final n = i < 0 ? '' : '${formatCountAr(i + 1)}. ';
    return '$n${currentTitle ?? progressLabel}';
  }

  String? get _currentStarted {
    final s = _currentStage;
    final d = s == null ? null : formatDateAr(s.happenedOn);
    return d == null || d.isEmpty ? null : d;
  }

  /// أول تلات بيانات: رقم الطلب، بداية التنفيذ، التسليم المتوقع.
  List<(String, String)> get _threeFacts =>
      facts.length <= 3 ? facts : facts.sublist(0, 3);

  List<(String, String)> get _restFacts =>
      facts.length <= 3 ? const [] : facts.sublist(3);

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
            // الدايرة أول حاجة تحت الهيدر: مفيش هيرو في صفحة التنفيذ،
            // وصورة الطلب مكانها صفحة المرحلة.
            if (showProgress) ...[
              const SizedBox(height: AppSpace.s6),
              Row(
                children: [
                  if (daysLeft != null && daysLeft!.trim().isNotEmpty)
                    SizedBox(
                      width: 86,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              'فاضل',
                              style: text.label.copyWith(
                                color: AppColors.faint,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              daysLeft!.trim(),
                              maxLines: 1,
                              style: text.label.copyWith(
                                color: AppColors.heading,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Center(
                      child: DayRing(
                        key: const ValueKey('duration_bar'),
                        value: progress,
                        label: dayNumber == null ? null : 'يوم',
                        center: _ringCenter,
                        caption: totalDays == null
                            ? null
                            : 'من ${formatCountAr(totalDays!)}',
                        footer: _ringFooter,
                        size: 168,
                      ),
                    ),
                  ),
                  if (deliveryDate != null && deliveryDate!.trim().isNotEmpty)
                    SizedBox(
                      width: 86,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'التسليم\nالمتوقع',
                            maxLines: 2,
                            style: text.label.copyWith(
                              color: AppColors.faint,
                              fontSize: 10.5,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            deliveryDate!.trim(),
                            maxLines: 2,
                            style: text.label.copyWith(
                              color: AppColors.heading,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ] else ...[
              Text(
                progressValue,
                textAlign: TextAlign.center,
                style: text.numeral.copyWith(color: AppColors.heading),
              ),
              if (progressNote != null &&
                  progressNote!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpace.s6),
                Text(
                  progressNote!.trim(),
                  textAlign: TextAlign.center,
                  style: text.label.copyWith(color: AppColors.faint),
                ),
              ],
            ],
            if (currentTitle != null) ...[
              const SizedBox(height: AppSpace.s16),
              // كارت الحالة الحالية: الرقم والاسم، البداية، ملاحظة الورشة،
              // وآخر سطر يقول المرحلة الجاية وموعدها المتوقع.
              SurfaceCard(
                onTap: onStageTap == null || _currentStage == null
                    ? null
                    : () => onStageTap!(_currentStage!),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetLabel('المرحلة الحالية'),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      _currentHeadline,
                      style: text.pageTitle.copyWith(color: AppColors.heading),
                    ),
                    if (_currentStarted != null) ...[
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        'بدأت ${_currentStarted!}',
                        style: text.label.copyWith(color: AppColors.faint),
                      ),
                    ],
                    if (currentNote != null &&
                        currentNote!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s12),
                      const Divider(height: 1, color: AppColors.hairline),
                      const SizedBox(height: AppSpace.s12),
                      const SheetLabel('ملاحظة الورشة'),
                      const SizedBox(height: AppSpace.s6),
                      Text(
                        currentNote!.trim(),
                        style: text.bodyLarge.copyWith(
                          color: AppColors.body,
                          height: 1.85,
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
                    if (nextLine != null && nextLine!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s12),
                      const Divider(height: 1, color: AppColors.hairline),
                      const SizedBox(height: AppSpace.s10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nextLine!.trim(),
                              style: text.label.copyWith(
                                color: AppColors.body,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_left,
                            size: 18,
                            color: AppColors.faint,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (_threeFacts.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s14),
              // تلات شيبس صغيرة جنب بعض — مش كارت لستة صفوف.
              Row(
                children: [
                  for (var i = 0; i < _threeFacts.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.s10,
                          vertical: AppSpace.s8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _threeFacts[i].$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.label.copyWith(
                                color: AppColors.faint,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: AppSpace.s4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                _threeFacts[i].$2,
                                maxLines: 1,
                                style: text.label.copyWith(
                                  color: AppColors.heading,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (_restFacts.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s8),
                Text(
                  _restFacts.map((f) => '${f.$1}: ${f.$2}').join('  ·  '),
                  style: text.label.copyWith(color: AppColors.faint),
                ),
              ],
            ],
            if (stages.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s16),
              // مراحل المشروع: خط زمني رأسي بالأرقام بدل الستيبر الأفقي
              // وبدل كارت الشارات.
              Text(
                'مراحل المشروع',
                style: text.pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s12),
              for (var i = 0; i < stages.length; i++)
                _TimelineRow(
                  stage: stages[i],
                  index: i + 1,
                  last: i == stages.length - 1,
                  onTap: onStageTap == null
                      ? null
                      : () => onStageTap!(stages[i]),
                ),
            ],
            const SizedBox(height: AppSpace.s16),
            AmberGradientButton(
              label: 'تواصل مع المشرف الفني',
              icon: Icons.chat_bubble_outline,
              onPressed: onChat,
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

/// صف في الخط الزمني الرأسي: رقم المرحلة في دايرة، خط واصل بينهم.
/// المرحلة الحالية بتاخد كارت بحدود عنبرية وشارة عدد الصور، والباقي صفوف
/// عادية بتقول «لم تبدأ بعد».
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.stage,
    required this.index,
    required this.last,
    this.onTap,
  });

  final ProductionStage stage;
  final int index;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final current = stage.state == StageState.current;
    final done = stage.state == StageState.done;
    final started = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stage.title,
          style: text.bodyLarge.copyWith(
            color: current || done ? AppColors.heading : AppColors.body,
            fontWeight: current ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        if (done && started.isNotEmpty)
          Text(
            'خلصت $started',
            style: text.label.copyWith(color: AppColors.faint),
          )
        else if (current) ...[
          if (started.isNotEmpty)
            Text(
              'بدأت $started',
              style: text.label.copyWith(color: AppColors.faint),
            ),
          if (expected.isNotEmpty)
            Text(
              'المتوقع $expected',
              style: text.label.copyWith(color: AppColors.faint),
            ),
        ] else if (stage.state == StageState.skipped)
          Text(
            'اتخطّت',
            style: text.label.copyWith(color: AppColors.faint),
          )
        else
          Text(
            'لم تبدأ بعد',
            style: text.label.copyWith(color: AppColors.faint),
          ),
      ],
    );

    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: current || done
                        ? const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [AppColors.amberSoft, AppColors.amberDeep],
                          )
                        : null,
                    color: current || done ? null : AppColors.inputFill,
                    border: current || done
                        ? null
                        : Border.all(color: AppColors.hairline),
                  ),
                  child: Text(
                    formatCountAr(index),
                    style: text.label.copyWith(
                      color: current || done
                          ? AppColors.onPrimary
                          : AppColors.faint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.hairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpace.s14),
              child: current
                  ? Container(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpace.s12,
                        AppSpace.s10,
                        AppSpace.s12,
                        AppSpace.s10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.55),
                          width: 1.4,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: body),
                              if (stage.hasPhotos) ...[
                                const SizedBox(width: AppSpace.s8),
                                Container(
                                  padding: const EdgeInsetsDirectional.symmetric(
                                    horizontal: AppSpace.s8,
                                    vertical: AppSpace.s3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.amberTint,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.photo_library_outlined,
                                        size: 13,
                                        color: AppColors.amberDeep,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${formatCountAr(stage.photos.length)} صورة',
                                        style: text.label.copyWith(
                                          color: AppColors.amberDeep,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const Icon(
                                Icons.chevron_left,
                                size: 18,
                                color: AppColors.faint,
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : body,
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
