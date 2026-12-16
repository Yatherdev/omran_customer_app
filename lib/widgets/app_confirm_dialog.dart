import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// Two-action confirmation used for destructive steps (delete a photo, cancel).
/// Returns true when confirmed. Never use a raw AlertDialog in a screen.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'تأكيد',
  String cancelLabel = 'إلغاء',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      title: Text(title, style: AppType.of(context).bodyStrong),
      content: message == null ? null : Text(message, style: AppType.of(context).caption.copyWith(color: AppColors.ink2)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel, style: AppType.of(context).label.copyWith(color: AppColors.ink2)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel,
            style: AppType.of(context).label.copyWith(color: destructive ? AppColors.danger : AppColors.primary),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
