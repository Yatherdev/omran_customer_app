import 'package:flutter/material.dart';

import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

/// زرار الرجوع الموحّد: دايرة بيضاء بحد رفيع وسهم للشمال.
/// النمط المعتمد من التصميم — كل شاشة فيها رجوع في الهيدر بتستخدمه.
class OmranBackButton extends StatelessWidget {
  const OmranBackButton({super.key, this.onTap});

  /// لو null بيرجع خطوة واحدة في الستاك.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppLocalizations.of(context).back,
      onPressed: onTap ?? () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.chevron_left, size: AppIconSize.xl, color: AppColors.primary),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.hairline),
        shape: const CircleBorder(),
      ),
    );
  }
}
