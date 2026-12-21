// شريط تحميل رفيع تحت الـapp bar — زي أمازون.
//
// بدل السبنر في نص الشاشة أو السكيلتون: الشريط بيمشي في أول الشاشة، والمحتوى
// اللي كان معروض بيفضل مكانه لحد ما الجديد يوصل.

import 'package:flutter/material.dart';

import '../core/theme/theme.dart';

class AppLoadingBar extends StatelessWidget {
  const AppLoadingBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 2.5,
          child: LinearProgressIndicator(
            minHeight: 2.5,
            backgroundColor: AppColors.page,
            color: AppColors.primary,
          ),
        ),
        const Expanded(child: SizedBox()),
      ],
    );
  }
}
