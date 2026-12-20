import 'package:flutter/material.dart';

import 'omran_dialogs.dart';

/// الغلاف القديم — بقى بينادي عيلة عمران.
///
/// كل الشاشات اللي بتنادي [showAppConfirmDialog] بتاخد الشكل الجديد من غير
/// ما يتلمس سطر فيها. الملف ده بديل للملف القديم اللي كان بيبني AlertDialog خام.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'تأكيد',
  String cancelLabel = 'إلغاء',
  bool destructive = false,
}) =>
    showOmranConfirm(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    );
