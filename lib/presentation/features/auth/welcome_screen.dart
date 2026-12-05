import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../brand/wordmark.dart';

/// C1 Welcome [p13]. Logo rings draw-in is subtle; keep it static for now.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const Wordmark(fontSize: 40),
              const SizedBox(height: AppSpacing.x8),
              Text('اعرف التكلفة', style: AppText.brandDisplay),
              const SizedBox(height: AppSpacing.x3),
              Text(
                'صوّر اللي عاجبك، والخبير يحسبهالك بند بند',
                style: AppText.body.copyWith(color: AppColors.textBrown),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 3),
              AppButton(
                label: 'ابدأ',
                style: AppButtonStyle.bright,
                onPressed: () => context.go('/phone'),
              ),
              const SizedBox(height: AppSpacing.x2),
              AppButton(
                label: 'عندي حساب',
                style: AppButtonStyle.outline,
                onPressed: () => context.go('/phone'),
              ),
              const SizedBox(height: AppSpacing.x4),
            ],
          ),
        ),
      ),
    );
  }
}
