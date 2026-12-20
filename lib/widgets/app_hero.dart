import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// The big line at the top of a screen body plus its grey explanation.
/// 19/700 with -0.3 letter spacing; the explanation is 11.5/1.55 #7A6B5E.
/// Keep the explanation to two lines. If it needs three, shorten the words.
class AppHero extends StatelessWidget {
  const AppHero({super.key, required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.of(context).sectionTitle),
        if (message != null) ...[
          const SizedBox(height: AppSpace.x1),
          Text(message!, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.fieldLabel)),
        ],
      ],
    );
  }
}
