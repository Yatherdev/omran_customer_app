import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import 'production_data.dart';

part 'production_view_blocks.dart';
part 'production_view_stages.dart';


// مقاسات الصفحة في مكان واحد.
const double _kMaxContentWidth = 620;
const double _kTabletBreakpoint = 700;
const double _kRingSize = 160;
const double _kRingBlockHeight = 168;
const double _kDelayIconSize = AppSize.iconSquare;
const double _kDeliveryButtonHeight = AppSize.cta;

// الخط الزمني: الدواير والخط.
const double _kDotSize = AppSize.iconButton;
const double _kDotBorder = AppBorder.focus;
const double _kDotBorderCurrent = AppBorder.strong;
const double _kDotShadowOpacity = 0.28;
const double _kLineWidth = AppBorder.strong;
const double _kLineInsetX = AppSpace.s16;
const double _kLineInsetY = AppSpace.s16;
const double _kChevronSize = AppIconSize.base;
const double _kPhotosBadgeIconSize = AppIconSize.sm;

// الكارد الزجاجي.
const double _kGlassAccentMix = 0.12;
const double _kGlassOpacity = 0.9;
const double _kGlassSheenOpacity = 0.07;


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
    this.currentNote,
    this.currentDelayReason,
    this.currentMeta,
    this.onStageTap,
    this.footNote,
    this.dayNumber,
    this.totalDays,
  });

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
                ).caption.copyWith(color: AppColors.faint),
              ),
            ],
          ],
        );
      },
    );
  }
}

