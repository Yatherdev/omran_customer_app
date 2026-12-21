import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/theme.dart';

/// شريط نسبة المدفوع: مسار بيج، الجزء المدفوع منه بلون العلامة، والنسبة في وسطه.
///
/// واحد للدفعات وللحساب المالي — الشكل لازم يفضل نفسه في المكانين.
class PaidProgressBar extends StatelessWidget {
  const PaidProgressBar({super.key, required this.paidPct});

  /// النسبة بالكامل (٠ إلى ١٠٠).
  final int paidPct;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: (paidPct / 100).clamp(0.0, 1.0),
              child: Container(
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          // النسبة على خلفية بيضا صغيرة عشان تتقرا فوق الجزء المدفوع وفوق الفاضي.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${arDigits(paidPct)}٪ مدفوع',
              style: AppText.of(context).caption.copyWith(color: AppColors.heading),
            ),
          ),
        ],
      ),
    );
  }
}
