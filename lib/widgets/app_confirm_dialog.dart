import 'package:flutter/material.dart';

import 'omran_dialogs.dart';
import '../l10n/app_localizations.dart';

/// الغلاف القديم — بقى بينادي عيلة عمران.
///
/// كل الشاشات اللي بتنادي [showAppConfirmDialog] بتاخد الشكل الجديد من غير
/// ما يتلمس سطر فيها. الملف ده بديل للملف القديم اللي كان بيبني AlertDialog خام.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) =>
    showOmranConfirm(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel ?? AppLocalizations.of(context).confirm,
      cancelLabel: cancelLabel ?? AppLocalizations.of(context).cancel,
      destructive: destructive,
    );
