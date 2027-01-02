import 'package:flutter/material.dart';

import '../../../../core/formatters.dart';
import '../../../../core/theme/theme.dart';
import '../../payment/payment_data.dart';
import '../../../../l10n/app_localizations.dart';

/// مدخل «دفعات الطلب»: صف زي صفوف الشاشة — أيقونة، عنوان، وسهم على الشمال.
class PaymentsEntryRow extends StatelessWidget {
  const PaymentsEntryRow({super.key, required this.due, required this.onTap});

  final DuePayment? due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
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
                  size: AppIconSize.base, color: AppColors.primary),
              const SizedBox(width: AppSpace.s9),
              Expanded(
                child: Text(
                  l10n.requestPayments,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(context).caption.copyWith(color: AppColors.primary),
                ),
              ),
              // القيمة في آخر الصف جنب السهم، والعنوان لوحده على اليمين.
              if (due != null) ...[
                Text(
                  f.egp(due!.totalEgp),
                  maxLines: 1,
                  style: AppText.of(context).caption.copyWith(color: AppColors.warm),
                ),
                const SizedBox(width: AppSpace.s8),
              ],
              const Icon(Icons.chevron_right, size: AppIconSize.base, color: AppColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}
