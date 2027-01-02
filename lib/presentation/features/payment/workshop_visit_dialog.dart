import 'package:flutter/material.dart';

import '../../../widgets/omran_dialogs.dart';
import '../../../l10n/app_localizations.dart';

/// زيارة الورشة للدفع كاش: رسالة بس.
///
/// المواعيد اتشالت من تطبيق العميل بقرار المالك، فمفيش اختيار يوم أو ساعة
/// ولا لوجو هنا. جدول `bookings` ودوال الحجز في الداتابيز سايبين للمستقبل،
/// والتطبيق مش بيندههم.
Future<void> showWorkshopVisitDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showOmranResult(
    context,
    title: l10n.workshopVisitTitle,
    message: l10n.workshopVisitMessage,
    tone: OmranDialogTone.confirm,
    buttonLabel: l10n.confirmOk,
  );
}
