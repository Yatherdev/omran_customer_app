import 'package:flutter/material.dart';
import '../core/kit/app_icons.dart';
import '../core/theme/theme.dart';

/// هيدر الشاشة: دايرة رجوع، العنوان، سطر الخطوة، وسطر الأوضة لما يكون فيه أوض.
/// الارتفاع ٤٨، و٦٦ لما يبقى فيه سطر أوضة. ممنوع AppBar خام في أي شاشة.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.roomLabel,
    this.actionLabel,
    this.onAction,
    this.onBack,
  });

  final String title;

  /// «الخطوة التالتة من خمس · الأسئلة»
  final String? subtitle;

  /// «الغرفة التانية من تلاتة · المطبخ». في طلبات الفرش الكامل بس.
  final String? roomLabel;

  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onBack;

  static const _heightWithRoom = 66.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: roomLabel == null ? AppSize.header : _heightWithRoom,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenPadding),
        child: Row(
          children: [
            // الدايرة بتفضل موجودة بعرضها حتى لو مفيش رجوع، عشان العنوان
            // ما يتزحلقش لما تختفي.
            if (onBack != null)
              AppIconButton(paths: OmranIcons.back, onTap: onBack)
            else
              const SizedBox(width: AppSize.backCircle),
            const SizedBox(width: AppSpace.blockGap),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppType.of(context).title, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: AppType.of(context).headerSub, overflow: TextOverflow.ellipsis),
                  if (roomLabel != null)
                    Text(roomLabel!,
                        style: AppType.of(context).tiny.copyWith(color: AppColors.ink3),
                        overflow: TextOverflow.ellipsis),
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
    );
  }
}

/// دايرة ٣٤ بكسل بإطار ١ بكسل، الشكل الوحيد لزر أيقونة في التصميم.
class AppIconButton extends StatelessWidget {
  const AppIconButton({super.key, required this.paths, this.onTap});

  final String paths;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
    );
  }
}
