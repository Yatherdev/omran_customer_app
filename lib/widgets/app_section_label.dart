import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// Small bold label above a block, e.g. «احتياجات القسم».
class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.ink2)),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}
