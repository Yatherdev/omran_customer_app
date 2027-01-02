// صفوف الأسئلة: رأس السؤال، صف الاختيار، العداد، والورقة اللي شايلاهم.
// شاشتين الأسئلة (الطراز والخامات / الاستخدام والأجهزة) بيستخدموا نفس
// الصفوف، فالشكل واحد في الاتنين.
import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_icons.dart';
import '../../../l10n/app_localizations.dart';



/// رأس قسم: دايرة رقم السؤال، والعنوان.
class QuestionHead extends StatelessWidget {
  const QuestionHead({
    required this.number,
    required this.title,
    this.badge,
  });

  final int number;
  final String title;

  /// شارة صغيرة على الشمال: «أكتر من اختيار» أو «مش داخل التسعير حاليًا».
  final String? badge;

  @override
  Widget build(BuildContext context) {
    // أدنى ارتفاع بس — مش ارتفاع ثابت: ارتفاع السطر (٢٦) أكبر من الدايرة،
    // والارتفاع الثابت كان بيقص نزلات الحروف العربية (ج · ل · ي).
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.numCircle),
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
          if (badge != null) ...<Widget>[
            const SizedBox(width: AppSpace.x2),
            // الشارة بتقصر بدل ما تزقّ الصف برّه الشاشة.
            Flexible(
              child: Text(
                badge!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    AppText.of(context).caption.copyWith(color: AppColors.ink3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// صف اختيار واحد. [multi] بيغيّر شكل العلامة من دايرة لمربع،
/// وبيتحدد من نوع السؤال اللي الشاشة شايلاه أصلاً.
class AnswerRow extends StatelessWidget {
  const AnswerRow({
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
        duration: AppDuration.fast,
        curve: Curves.easeOut,
        // الارتفاع أدنى مش ثابت: لو النص لفّ على سطرين الكارت بيكبر بدل
        // ما يعمل overflow.
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.rowPadH,
          vertical: AppSpace.s6,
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
            AnswerMark(picked: picked, multi: multi),
          ],
        ),
      ),
    );
  }
}

/// صف العداد: نفس شكل صف الاختيار، بس بعلامة + و− بدل الدايرة.
/// بيبدأ من صفر والعميل يزيد ويقلل على طول.
class CounterRow extends StatelessWidget {
  const CounterRow({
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
        vertical: AppSpace.s6,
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
          CounterButton(
            paths: OmranIcons.minus,
            onTap: value > 0 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: AppSize.counterSlot,
            child: Center(
              child: Text(
                AppFormats.of(AppLocalizations.of(context).localeName).digits(value),
                style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.ink),
              ),
            ),
          ),
          CounterButton(
            paths: OmranIcons.plus,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

/// زرار + أو − صغير جوه صف العداد. نفس حدود الديزاين: ورقي بإطار رفيع.
class CounterButton extends StatelessWidget {
  const CounterButton({required this.paths, this.onTap});

  final String paths;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: AppSize.counterButton,
        height: AppSize.counterButton,
        decoration: BoxDecoration(
          color: AppColors.paper,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.radioBorder),
        ),
        child: Center(
          child: AppIcon(paths, size: AppIconSize.xs, color: AppColors.ink2),
        ),
      ),
    );
  }
}

/// العلامة: دايرة للسؤال اللي اختياره واحد، ومربع للسؤال اللي اختياره متعدد.
class AnswerMark extends StatelessWidget {
  const AnswerMark({required this.picked, required this.multi});

  final bool picked;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final radius = multi ? BorderRadius.circular(AppRadius.mark) : null;
    return Container(
      width: AppSize.radio,
      height: AppSize.radio,
      decoration: BoxDecoration(
        color: picked ? AppColors.primary : AppColors.paper,
        shape: multi ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: radius,
        border: Border.all(
          color: picked ? AppColors.primary : AppColors.radioBorder,
          width: AppBorder.focus,
        ),
      ),
      child: picked
          ? Center(
              child: multi
                  ? const AppIcon(OmranIcons.check,
                      size: AppIconSize.check, color: AppColors.onAccent)
                  : Container(
                      width: AppSize.answerDot,
                      height: AppSize.answerDot,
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
class QuestionsSheet extends StatelessWidget {
  const QuestionsSheet({required this.children, required this.scrolls});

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
        border: Border.all(color: AppColors.inputBorder, width: AppBorder.focus),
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
                left: AppBorder.hairline,
                right: AppBorder.hairline,
                bottom: AppBorder.hairline,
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

/// ارتفاع الورقة المتاح للصفوف: ٥٦٣ ناقص ٧ هامش أمان.
const _sheetRoom = AppSize.questionSheetRoom;

/// ارتفاع صف واحد من عدد الأسئلة وإجمالي الاختيارات.
/// ٤٨ = رأس القسم، ٤ = المسافة بين الصفوف، ٥٥٦ = مساحة الورقة.
double questionRowHeight(int questions, int answers) {
  if (answers == 0) return AppSize.rowMax;
  final room = (_sheetRoom -
          AppSize.questionHead * questions -
          AppSpace.rowGap * (answers - questions)) /
      answers;
  return room.clamp(AppSize.rowMin, AppSize.rowMax);
}
