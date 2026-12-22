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
    // من غير Expanded: الشريط بيتحط كـbody جوه AppFlowBody، والـbody بيقعد
    // جوه ListView بارتفاع مفتوح — وExpanded جوه ارتفاع مفتوح بيفشل
    // (RenderFlex children have non-zero flex but incoming height constraints
    // are unbounded). في المساحة المفتوحة الشريط بياخد ارتفاعه بس، ولو الأب
    // إدّاه ارتفاع مقفول الـColumn بيتمدد لوحده من غير Expanded.
    return Column(
      mainAxisSize: MainAxisSize.min,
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
      ],
    );
  }
}
