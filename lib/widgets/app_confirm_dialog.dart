import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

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
      title: Text(title, style: AppType.bodyStrong),
      content: message == null ? null : Text(message, style: AppType.caption.copyWith(color: AppColors.ink2)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel, style: AppType.label.copyWith(color: AppColors.ink2)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel,
            style: AppType.label.copyWith(color: destructive ? AppColors.danger : AppColors.accent),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
