import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_card.dart';

/// كارت الحالة في الرئيسية لما العميل لسه ما عملش طلب.
///
/// نفس شكل [HomeCurrentRequestCard] — أيقونة، «طلبك الحالي»، عنوان، وسم،
/// وشريط الخطوات التلاتة — بس الكارت منظر بس: مش بيتضغط ومفيش زرار جواه.
///
/// الشريط بيتحرك لوحده دورتين بس كل مرة التطبيق يتفتح، وبعدها يسكت واقف
/// على أول خطوة. أول ما يبقى للعميل طلب حقيقي، الكارت ده يتشال ويظهر
/// [HomeCurrentRequestCard] مكانه.
class HomeNoOrderHintCard extends StatefulWidget {
  const HomeNoOrderHintCard({super.key});

  @override
  State<HomeNoOrderHintCard> createState() => _HomeNoOrderHintCardState();
}

class _HomeNoOrderHintCardState extends State<HomeNoOrderHintCard>
    with SingleTickerProviderStateMixin {
  /// عشان الحركة تشتغل مرة واحدة كل ما التطبيق يتفتح، مش كل مرة نرجع
  /// للرئيسية من تاب تاني.
  static bool _playedThisRun = false;

  static List<String> _stepsFor(AppLocalizations l10n) =>
      [l10n.hintStepRequest, l10n.hintStepQuote, l10n.hintStepDelivery];
  static List<String> _chipsFor(AppLocalizations l10n) =>
      [l10n.hintChipReceived, l10n.hintChipQuote, l10n.hintChipInProgress];

  /// دورتين، كل دورة ٤.٥ ثانية.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 9000),
  );

  @override
  void initState() {
    super.initState();
    if (_playedThisRun) {
      // خلصت في نفس فتحة التطبيق: نبدأ من الآخر، واللي يساوي أول خطوة.
      _controller.value = 1;
    } else {
      _playedThisRun = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// الشريط بيمشي أسرع شوية من الدورة، وبيقف على الخطوة التالتة آخر كل
  /// دورة قبل ما الدورة اللي بعدها تبدأ. من غير الوقفة دي الخطوة التالتة
  /// بتعدّي في فريم واحد، ووسم «قيد التنفيذ» ما بيتشافش خالص.
  static const double _peakLead = 2.4;

  /// 0 = لسه في أول خطوة، 1 = خلصت الخطوة الأولى، 2 = خلصت التلاتة.
  double get _progress {
    final cycle = (_controller.value * 2) % 1.0;
    return (Curves.easeInOut.transform(cycle) * _peakLead).clamp(0.0, 2.0);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.x3),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _progress;
          // نفس الرقم اللي بيرسم الشريط هو اللي بيختار الوسم، عشان
          // الاتنين ما يختلفوش في أي فريم: الخطوة الشغالة = floor(progress).
          final stage = progress.floor().clamp(0, 2).toInt();
          final chipIsGold = stage == 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: AppSize.iconButton,
                    height: AppSize.iconButton,
                    decoration: BoxDecoration(
                      color: AppColors.oak100,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      color: AppColors.textBrown,
                    ),
                  ),
                  const SizedBox(width: AppSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).currentOrder,
                          style: text.caption.copyWith(color: AppColors.muted),
                        ),
                        Text(
                          AppLocalizations.of(context).hintTrackOrder,
                          style: text.sectionTitle
                              .copyWith(color: AppColors.heading),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.x2,
                      vertical: AppSpace.s4,
                    ),
                    decoration: BoxDecoration(
                      color: chipIsGold ? AppColors.oak100 : AppColors.sage100,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      _chipsFor(AppLocalizations.of(context))[stage],
                      style: text.caption.copyWith(
                        color: chipIsGold
                            ? AppColors.accentGold
                            : AppColors.sage700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x4),
              _HintStepBar(
                  steps: _stepsFor(AppLocalizations.of(context)),
                  progress: progress),
            ],
          );
        },
      ),
    );
  }
}

/// شريط الخطوات التلاتة في كارت الهينت: بيتعبّى من اليمين للشمال مع
/// [progress] من 0 لـ 2.
class _HintStepBar extends StatelessWidget {
  const _HintStepBar({required this.steps, required this.progress});

  final List<String> steps;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s18),
                child: _HintConnector(
                  fill: (progress - (i - 1)).clamp(0.0, 1.0).toDouble(),
                ),
              ),
            ),
          _HintNode(
            index: i,
            label: steps[i],
            progress: progress,
            text: text,
          ),
        ],
      ],
    );
  }
}

/// الخط بين خطوتين: رمادي، وبيتعبّى أخضر من اليمين للشمال.
class _HintConnector extends StatelessWidget {
  const _HintConnector({required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          height: AppSize.hintBar,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.hairline,
                    borderRadius: BorderRadius.circular(AppRadius.hintBar),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: constraints.maxWidth * fill,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.sage600,
                    borderRadius: BorderRadius.circular(AppRadius.hintBar),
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

/// دايرة خطوة واحدة: رمادية قبل، ذهبية وهي شغالة، خضراء بعلامة صح بعدها.
class _HintNode extends StatelessWidget {
  const _HintNode({
    required this.index,
    required this.label,
    required this.progress,
    required this.text,
  });

  final int index;
  final String label;
  final double progress;
  final AppText text;

  @override
  Widget build(BuildContext context) {
    final done = progress >= index + 1;
    final current = !done && progress >= index;
    final t = (progress - index).clamp(0.0, 1.0).toDouble();
    // نبضة بسيطة للدايرة الشغالة: تكبر وتصغر في نص الخطوة.
    final pulse = t < 0.5 ? t * 2 : (1 - t) * 2;
    final scale = current ? 1 + 0.12 * pulse : 1.0;

    final Color fill = done
        ? AppColors.sage600
        : current
            ? AppColors.accentGold
            : AppColors.oak100;
    final Color border = done
        ? AppColors.sage600
        : current
            ? AppColors.accentGold
            : AppColors.hairline;

    return Column(
      children: [
        Transform.scale(
          scale: scale,
          child: Container(
            width: AppSize.stepNode,
            height: AppSize.stepNode,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: border, width: 2),
            ),
            child: Center(
              child: done
                  ? const Icon(Icons.check, size: 15, color: AppColors.white)
                  : Text(
                      arDigits(index + 1),
                      style: text.caption.copyWith(
                        color: current ? AppColors.white : AppColors.muted,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        SizedBox(
          width: AppSize.stepLabelWidth,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.caption.copyWith(
              color: done || current ? AppColors.textBrown : AppColors.oak500,
            ),
          ),
        ),
      ],
    );
  }
}
