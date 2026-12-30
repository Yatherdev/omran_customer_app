part of 'stage_detail_screen.dart';

/// شريط المراحل: خط رفيع على الخلفية مباشرة — من غير أي بليل خلفه.
/// اللي قبل المرحلة الحالية مليان، والمرحلة الحالية أكبر عُقدة وأبرزها.
class _StagePills extends StatelessWidget {
  const _StagePills({required this.stages, required this.index});

  final List<ProductionStage> stages;
  final int index;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
    final n = stages.length;
    return LayoutBuilder(
      builder: (context, box) {
        final cell = box.maxWidth / n;
        const nodeBox = _kStepperNodeSize;
        const lineTop = nodeBox / 2 - 1;
        final trackStart = cell / 2;
        final trackWidth = cell * (n - 1);
        final filled = cell * index;
        return Stack(
          children: [
            PositionedDirectional(
              start: trackStart,
              width: trackWidth,
              top: lineTop,
              child: Container(
                height: _kStepperLineHeight,
                color: AppColors.stepTrack,
              ),
            ),
            if (filled > 0)
              PositionedDirectional(
                start: trackStart,
                width: filled,
                top: lineTop,
                child: Container(
                  height: _kStepperLineHeight,
                  color: AppColors.primary,
                ),
              ),
            Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Column(
                      children: [
                        SizedBox(
                          height: nodeBox,
                          child: Center(child: _node(text, f, i)),
                        ),
                        const SizedBox(height: AppSpace.s6),
                        Text(
                          stages[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: text.caption.copyWith(
                            color: i == index
                                ? AppColors.heading
                                : AppColors.faint,
                            fontWeight: i == index
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _node(AppText text, AppFormats f, int i) {
    final number = f.count(i + 1);
    if (i < index) {
      // مرحلة خلصت: دايرة صغيرة مليانة وعلامة صح.
      return Container(
        width: _kStepperNodeSmall,
        height: _kStepperNodeSmall,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
        ),
        child: const Icon(
          Icons.check_rounded,
          size: _kStepperCheckSize,
          color: AppColors.onAccent,
        ),
      );
    }
    if (i == index) {
      // المرحلة الحالية: أكبر عُقدة، بحدود فاتحة سميكة تبرزها.
      return Container(
        width: _kStepperNodeSize,
        height: _kStepperNodeSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
          border: Border.all(
            color: AppColors.accentSoft,
            width: _kStepperNodeBorder,
          ),
        ),
        child: Text(
          number,
          style: text.caption.copyWith(
            color: AppColors.onAccent,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return Container(
      width: _kStepperNodeSmall,
      height: _kStepperNodeSmall,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.canvas,
        border: Border.all(
          color: AppColors.hairline,
          width: _kStepperNodeBorderThin,
        ),
      ),
      child: Text(number, style: text.caption.copyWith(color: AppColors.faint)),
    );
  }
}
