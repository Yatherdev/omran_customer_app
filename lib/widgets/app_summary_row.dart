import 'package:flutter/material.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

/// One row of the review screen: a title, the real values, and an edit action.
/// `missing = true` renders the "add this" row on a tinted background.
class AppSummaryRow extends StatelessWidget {
  const AppSummaryRow({
    super.key,
    required this.title,
    required this.detail,
    this.onEdit,
    this.missing = false,
    this.onAdd,
  });

  final String title;
  final String detail;
  final VoidCallback? onEdit;
  final bool missing;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10),
      decoration: missing
          ? BoxDecoration(
              color: AppColors.warmBg,
              borderRadius: BorderRadius.circular(AppRadius.banner),
              border: Border.all(color: AppColors.warmBorder),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.of(context).body.copyWith(color: AppColors.body)),
                const SizedBox(height: AppSpace.s2),
                Text(
                  detail,
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: missing ? AppColors.warm : AppColors.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          if (missing)
            TextButton(
              onPressed: onAdd,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.x2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(l10n.addAction, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.warm)),
            )
          else
            TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.x2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(l10n.editAction, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.primary)),
            ),
        ],
      ),
    );
  }
}
