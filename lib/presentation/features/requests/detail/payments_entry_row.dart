import 'package:flutter/material.dart';

import '../../../../core/formatters.dart';
import '../../../../core/theme/theme.dart';
import '../../../features/payment/payment_data.dart';

/// مدخل «دفعات الطلب»: صف زي صفوف الشاشة — أيقونة، عنوان، وسهم على الشمال.
class PaymentsEntryRow extends StatelessWidget {
  const PaymentsEntryRow({super.key, required this.due, required this.onTap});

  final DuePayment? due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
        context.sizes.d(4 * Sizes.designWidth / 100).clamp(12, 18));
    return Material(
      color: AppColors.accentSoft,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.sizes.d(2.6 * Sizes.designWidth / 100).clamp(8, 12),
            vertical: context.sizes.d(2.6 * Sizes.designWidth / 100).clamp(8, 12),
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.border2),
          ),
          child: Row(
            children: [
              const Icon(Icons.payments_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'دفعات الطلب',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: context.sizes.f(3.2 * Sizes.designWidth / 100).clamp(11, 13.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              // القيمة في آخر الصف جنب السهم، والعنوان لوحده على اليمين.
              if (due != null) ...[
                Text(
                  formatEgp(due!.totalEgp),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: context.sizes.f(2.9 * Sizes.designWidth / 100).clamp(10, 12),
                    color: AppColors.warm,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Icon(Icons.chevron_right, size: 18, color: AppColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
