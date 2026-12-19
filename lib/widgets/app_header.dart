import 'package:flutter/material.dart';
import '../core/kit/app_icons.dart';
import '../core/offline_status.dart';
import '../core/theme/theme.dart';

/// هيدر الشاشة: دايرة رجوع، العنوان، سطر الخطوة، وسطر الأوضة لما يكون فيه أوض.
/// الارتفاع ٤٨، و٦٦ لما يبقى فيه سطر أوضة. ممنوع AppBar خام في أي شاشة.
/// الفرق بين مساحة لمس زرار الرجوع والدايرة المرسومة.
const double _backInset = (AppSize.backTap - AppSize.backCircle) / 2;

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.onBack,
  });

  final String title;

  /// «الخطوة التالتة من خمس · الأسئلة»
  final String? subtitle;

  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
      height: AppSize.header,
      child: Padding(
        // الهامش بيقل بقيمة الفرق بين مساحة اللمس والدايرة، فمكان الدايرة
        // والعنوان على الشاشة زي التصميم بالحرف رغم إن مساحة اللمس أكبر.
        padding: const EdgeInsetsDirectional.only(
          start: AppSpace.screenPadding - _backInset,
          end: AppSpace.screenPadding,
        ),
        child: Row(
          children: [
            // الدايرة بتفضل موجودة بعرضها حتى لو مفيش رجوع، عشان العنوان
            // ما يتزحلقش لما تختفي.
            if (onBack != null)
              AppIconButton(
                  paths: OmranIcons.back, onTap: onBack, label: 'رجوع')
            else
              const SizedBox(width: AppSize.backTap, height: AppSize.backTap),
            const SizedBox(width: AppSpace.blockGap - _backInset),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppType.of(context).title, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: AppType.of(context).headerSub, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (actionLabel != null)
              TextButton(
                onPressed: onAction,
                child: Text(
                  actionLabel!,
                  style: AppType.of(context).caption
                      .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
        ),
        const _OfflineStrip(),
      ],
    );
  }
}

/// شريط صغير تحت الهيدر: بيظهر بس وهو شايف إن آخر طلب فشل بسبب الشبكة،
/// وبيختفي لوحده أول ما طلب يرجّع رد. مش بياخد مساحة وهو مخفي.
class _OfflineStrip extends StatelessWidget {
  const _OfflineStrip();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: OfflineStatus.instance,
      builder: (context, _) {
        if (!OfflineStatus.instance.offline) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          color: AppColors.dangerBg,
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
          child: Text(
            'مفيش اتصال — جرّب تاني',
            textAlign: TextAlign.center,
            style: AppType.of(context).tiny.copyWith(color: AppColors.danger),
          ),
        );
      },
    );
  }
}

/// دايرة ٣٤ بكسل بإطار ١ بكسل، الشكل الوحيد لزر أيقونة في التصميم.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.paths,
    this.onTap,
    this.label,
  });

  final String paths;
  final VoidCallback? onTap;

  /// الاسم اللي قارئ الشاشة بيقوله. الزر أيقونة بس، فمن غير الاسم ده
  /// قارئ الشاشة بيقول «زر» من غير ما يقول بيعمل إيه.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        // مساحة اللمس ٤٤ والدايرة المرسومة ٣٤ في نصها: الإيد بتلاقي الزر
        // من غير ما شكله يتغيّر.
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: AppSize.backTap,
          height: AppSize.backTap,
          child: Center(
            child: Container(
              width: AppSize.backCircle,
              height: AppSize.backCircle,
              decoration: BoxDecoration(
                color: AppColors.paper,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: Center(child: AppIcon(paths, size: 16)),
            ),
          ),
        ),
      ),
    );
  }
}
