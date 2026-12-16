import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// Short bottom message. One call per action, no stacking.
void showAppToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: AppType.of(context).caption.copyWith(color: AppColors.onAccent)),
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.banner)),
        margin: const EdgeInsets.all(AppSpace.x4),
        duration: const Duration(seconds: 3),
      ),
    );
}
