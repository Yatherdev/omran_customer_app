import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';

export '../../../data/payment_repository.dart';

/// مبلغ بأرقام عربية — كل مسار الفلوس بيمشي من هنا.
String egpText(num v) => formatEgp(v);

class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.sheetBorder),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: child,
    );
  }
}
