import 'package:flutter/material.dart';

import '../core/theme/theme.dart';

/// أسطح ومكوّنات اتجاه «طبقات»: كارت أبيض بحد واضح وظل خفيف، شريحة حالة،
/// وسم قسم، صف بيانات، خطوة من خطوات الانتظار، وزرار حدّي.
///
/// الهوية زي ما هي: كل لون من [AppColors] وكل مسافة من [AppSpace].
/// الكارت هو اللي بيشيل الشغل البصري، فالصفحة بتبان طبقات مش خلفية واحدة.

/// نصف قطر الكارت في الاتجاه ده. أكبر من [AppRadius.card] عشان الكارت
/// يبان جسم لوحده على الخلفية الرملية.
const double _surfaceRadius = 18;

/// ظل الكارت: ظل [AppShadow.card] اللي في التصميم + طبقة أوسع تخفّف الحرف.
const List<BoxShadow> _surfaceShadow = <BoxShadow>[
  ...AppShadow.card,
  BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 10)),
];

/// كارت المحتوى الأساسي: أبيض، حد #DDD5CA، radius ١٨، وظل خفيف.
class OmranSurface extends StatelessWidget {
  const OmranSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.x3),
    this.fillColor,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;

  /// لون خلفية بديل لكروت التمييز (مثلًا كارت المحادثة العامة).
  final Color? fillColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor ?? AppColors.paper,
        borderRadius: BorderRadius.circular(_surfaceRadius),
        border: Border.all(color: borderColor ?? AppColors.inputBorder),
        boxShadow: _surfaceShadow,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(_surfaceRadius),
      onTap: onTap,
      child: content,
    );
  }
}

/// حالة الشريحة: هادية، دافية، خطر، أو نجاح.
enum OmranPillTone { quiet, warm, danger, success }

/// شريحة حالة صغيرة: خلفية بلون الحالة وحد بنفس العائلة، ونص ١١/٧٠٠.
class OmranStatusPill extends StatelessWidget {
  const OmranStatusPill({
    super.key,
    required this.label,
    this.tone = OmranPillTone.quiet,
    this.withDot = false,
  });

  final String label;
  final OmranPillTone tone;

  /// نقطة صغيرة قبل الكلام — للشكل النصي بدون خلفية.
  final bool withDot;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    switch (tone) {
      case OmranPillTone.warm:
        bg = AppColors.warmBg;
        fg = AppColors.warm;
        border = AppColors.warmBorder;
      case OmranPillTone.danger:
        bg = AppColors.errorTint;
        fg = AppColors.error;
        border = AppColors.errorBorder;
      case OmranPillTone.success:
        bg = AppColors.successTint;
        fg = AppColors.success;
        border = AppColors.successBorder;
      case OmranPillTone.quiet:
        bg = AppColors.inputFill;
        fg = AppColors.muted;
        border = AppColors.iconSquareBorder;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (withDot) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: AppText.of(context).tiny.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  height: 1.6,
                ),
          ),
        ],
      ),
    );
  }
}

/// وسم قسم: شرطة برتقالية قصيرة، الكلمة، وخط رفيع بيكمّل السطر.
class OmranSectionRule extends StatelessWidget {
  const OmranSectionRule(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.brandOrange,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          text,
          style: AppText.of(context).caption.copyWith(
                color: AppColors.labelSection,
                fontWeight: FontWeight.w700,
                fontSize: AppFont.caption,
              ),
        ),
        const SizedBox(width: AppSpace.x2),
        if (trailing != null) ...[trailing!, const SizedBox(width: AppSpace.x2)],
        const Expanded(child: Divider(height: 1, color: AppColors.hairline)),
      ],
    );
  }
}

/// صف «اسم / قيمة» داخل كارت الملخص.
class OmranKeyValueRow extends StatelessWidget {
  const OmranKeyValueRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            label,
            style: AppText.of(context).caption.copyWith(color: AppColors.fieldLabel),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              // القيمة نص ١٤/٤٠٠ بلون العناوين: وزن عادي زي السلم، مش عنوان.
              style: AppText.of(context)
                  .body
                  .copyWith(color: AppColors.heading),
            ),
          ),
        ],
      ),
    );
  }
}

/// مربع رقم صغير في ملخص الطلب.
class OmranStatTile extends StatelessWidget {
  const OmranStatTile({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: AppColors.iconSquareBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              // السلم: الرقم الكبير ٢٠/٧٠٠ (AppText.title) — مش مقاس مخترع.
              style: AppText.of(context).title.copyWith(height: 1.2),
            ),
            const SizedBox(height: 1),
            Text(label, style: AppText.of(context).tiny),
          ],
        ),
      ),
    );
  }
}

/// خطوة من «إيه اللي جاي»: رقم صغير في دايرة، وتحتها سطر واحد.
class OmranNextStepRow extends StatelessWidget {
  const OmranNextStepRow({
    super.key,
    required this.index,
    required this.text,
    this.last = false,
  });

  final String index;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(top: last ? 2 : 8, bottom: last ? 0 : 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.dividerSoft)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 21,
            height: 21,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: Center(
              child: Text(
                index,
                style: AppText.of(context).tiny.copyWith(
                      color: AppColors.labelSection,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: AppText.of(context).caption.copyWith(
                    color: AppColors.body,
                    fontSize: AppFont.caption,
                    height: 1.5,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// زرار حدّي بعرض الكارت: إطار واضح، خلفية بيضاء، وأيقونة اختيارية.
class OmranGhostButton extends StatelessWidget {
  const OmranGhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: Material(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.inputBorder, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 17, color: AppColors.primary),
                  const SizedBox(width: AppSpace.x2),
                ],
                Text(
                  label,
                  style: AppText.of(context).caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: AppFont.body,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// خط الانتظار: تم الاستلام ← المراجعة الفنية (دلوقتي) ← عرض السعر.
class OmranWaitStepper extends StatelessWidget {
  const OmranWaitStepper({
    super.key,
    required this.doneLabel,
    required this.currentLabel,
    required this.nextLabel,
  });

  final String doneLabel;
  final String currentLabel;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  const SizedBox(width: 22),
                  const Expanded(
                    child: Divider(height: 2, color: AppColors.stepTrack),
                  ),
                  const SizedBox(width: 22),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _circle(context, done: true, current: false, text: ''),
                  _circle(context, done: false, current: true, text: '٢'),
                  _circle(context, done: false, current: false, text: '٣'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label(context, doneLabel, true, false),
            _label(context, currentLabel, false, true),
            _label(context, nextLabel, false, false),
          ],
        ),
      ],
    );
  }

  Widget _circle(
    BuildContext context, {
    required bool done,
    required bool current,
    required String text,
  }) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: done ? AppColors.stepDone : AppColors.paper,
        shape: BoxShape.circle,
        border: Border.all(
          color: done
              ? AppColors.stepDone
              : current
                  ? AppColors.brandOrange
                  : AppColors.stepTrack,
          width: 2,
        ),
        boxShadow: current
            ? const <BoxShadow>[
                BoxShadow(color: AppColors.warmBorder, blurRadius: 0, spreadRadius: 4),
              ]
            : null,
      ),
      child: Center(
        child: done
            ? const Icon(Icons.check, size: 15, color: AppColors.onPrimary)
            : Text(
                text,
                style: AppText.of(context).tiny.copyWith(
                      color: current ? AppColors.brandOrange : AppColors.faint,
                      fontWeight: FontWeight.w700,
                    ),
              ),
      ),
    );
  }

  Widget _label(BuildContext context, String text, bool done, bool current) {
    return SizedBox(
      width: 88,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.of(context).tiny.copyWith(
              color: current
                  ? AppColors.heading
                  : done
                      ? AppColors.labelSection
                      : AppColors.faint,
              fontWeight: current || done ? FontWeight.w700 : FontWeight.w400,
              height: 1.4,
            ),
      ),
    );
  }
}
