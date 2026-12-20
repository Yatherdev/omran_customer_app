import 'package:flutter/material.dart';

import '../../../widgets/omran_dialogs.dart';

/// زيارة الورشة للدفع كاش: رسالة بس.
///
/// المواعيد اتشالت من تطبيق العميل بقرار المالك، فمفيش اختيار يوم أو ساعة
/// ولا لوجو هنا. جدول `bookings` ودوال الحجز في الداتابيز سايبين للمستقبل،
/// والتطبيق مش بيندههم.
Future<void> showWorkshopVisitDialog(BuildContext context) {
  return showOmranResult(
    context,
    title: 'الدفع كاش في الورشة',
    message: 'منتظرين زيارتك في الورشة.',
    tone: OmranDialogTone.confirm,
    buttonLabel: 'تمام',
  );
}
