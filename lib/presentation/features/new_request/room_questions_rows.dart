part of 'room_questions_screen.dart';


/// رأس قسم: دايرة رقم السؤال، والعنوان.
class _QuestionHead extends StatelessWidget {
  const _QuestionHead({required this.number, required this.title});

  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.numCircle,
      child: Row(
        children: [
          Container(
            width: AppSize.numCircle,
            height: AppSize.numCircle,
            decoration: BoxDecoration(
              color: AppColors.chip,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.iconSquareBorder),
            ),
            child: Center(
              child: Text(
                AppFormats.of(AppLocalizations.of(context).localeName).digits(number),
                style: AppText.of(context).caption.copyWith(color: AppColors.muted)
                    .copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          Expanded(
            child: Text(
              title,
              style:
                  AppText.of(context).sectionTitle.copyWith(color: AppColors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// صف اختيار واحد. [multi] بيغيّر شكل العلامة من دايرة لمربع،
/// وبيتحدد من نوع السؤال اللي الشاشة شايلاه أصلاً.
class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.label,
    required this.picked,
    required this.height,
    required this.multi,
    required this.onTap,
  });

  final String label;
  final bool picked;
  final double height;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        // الارتفاع أدنى مش ثابت: لو النص لفّ على سطرين الكارت بيكبر بدل
        // ما يعمل overflow.
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.rowPadH,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: picked ? AppColors.rowFillPicked : AppColors.rowFill,
          borderRadius: BorderRadius.circular(AppRadius.row),
          border: Border.all(
            color: picked ? AppColors.primary : AppColors.rowBorder,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style:
                    (picked ? AppText.of(context).body.copyWith(color: AppColors.body) : AppText.of(context).body.copyWith(color: AppColors.body))
                        .copyWith(color: AppColors.ink),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.x2),
            _Mark(picked: picked, multi: multi),
          ],
        ),
      ),
    );
  }
}

/// صف العداد: نفس شكل صف الاختيار، بس بعلامة + و− بدل الدايرة.
/// بيبدأ من صفر والعميل يزيد ويقلل على طول.
class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.height,
    required this.onChanged,
  });

  final String label;
  final int value;
  final double height;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.rowPadH,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.rowFill,
        borderRadius: BorderRadius.circular(AppRadius.row),
        border: Border.all(color: AppColors.rowBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          _CounterButton(
            paths: OmranIcons.minus,
            onTap: value > 0 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 34,
            child: Center(
              child: Text(
                AppFormats.of(AppLocalizations.of(context).localeName).digits(value),
                style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.ink),
              ),
            ),
          ),
          _CounterButton(
            paths: OmranIcons.plus,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

/// زرار + أو − صغير جوه صف العداد. نفس حدود الديزاين: ورقي بإطار رفيع.
class _CounterButton extends StatelessWidget {
  const _CounterButton({required this.paths, this.onTap});

  final String paths;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.paper,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.radioBorder),
        ),
        child: Center(
          child: AppIcon(paths, size: 12, color: AppColors.ink2),
        ),
      ),
    );
  }
}

/// العلامة: دايرة للسؤال اللي اختياره واحد، ومربع للسؤال اللي اختياره متعدد.
class _Mark extends StatelessWidget {
  const _Mark({required this.picked, required this.multi});

  final bool picked;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final radius = multi ? BorderRadius.circular(4) : null;
    return Container(
      width: AppSize.radio,
      height: AppSize.radio,
      decoration: BoxDecoration(
        color: picked ? AppColors.primary : AppColors.paper,
        shape: multi ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: radius,
        border: Border.all(
          color: picked ? AppColors.primary : AppColors.radioBorder,
          width: 1.6,
        ),
      ),
      child: picked
          ? Center(
              child: multi
                  ? const AppIcon(OmranIcons.check,
                      size: 10, color: AppColors.onAccent)
                  : Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: AppColors.rowFillPicked,
                        shape: BoxShape.circle,
                      ),
                    ),
            )
          : null,
    );
  }
}

/// الورقة: كل الأسئلة في ورقة واحدة، مفصولة بخطوط رقيقة،
/// وبتسكرول لوحدها لو المحتوى أطول من الشاشة.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.children, required this.scrolls});

  final List<Widget> children;
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final body =
        Column(mainAxisSize: MainAxisSize.min, children: children);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.inputBorder, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Stack(
          children: [
            if (scrolls)
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sheetPadH),
                child: body,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sheetPadH),
                child: body,
              ),
            // تلاشي آخر الورقة، عشان يبان إن فيه باقي. بيظهر بس لما بيسكرول.
            if (scrolls)
              Positioned(
                left: 1,
                right: 1,
                bottom: 1,
                height: AppSize.sheetFade,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        bottom:
                            Radius.circular(AppRadius.card - 1),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.3, 1], // شفاف لحد ٣٠٪ من فوق، وبعدها أبيض كامل
                        colors: [
                          Colors.transparent,
                          AppColors.paper,
                          AppColors.paper,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ارتفاع صف واحد من عدد الأسئلة وإجمالي الاختيارات.
/// ٤٨ = رأس القسم، ٤ = المسافة بين الصفوف، ٥٥٦ = مساحة الورقة.
double _rowHeight(int questions, int answers) {
  if (answers == 0) return AppSize.rowMax;
  final room = (_sheetRoom -
          48 * questions -
          AppSpace.rowGap * (answers - questions)) /
      answers;
  return room.clamp(AppSize.rowMin, AppSize.rowMax);
}
