import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// زيارة الورشة للدفع كاش: رسالة بس.
///
/// المواعيد اتشالت من تطبيق العميل بقرار المالك، فمفيش اختيار يوم أو ساعة
/// ولا لوجو هنا. جدول `bookings` ودوال الحجز في الداتابيز سايبين للمستقبل،
/// والتطبيق مش بيندههم.
Future<void> showWorkshopVisitDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      title: Text('الدفع كاش في الورشة', style: AppText.of(ctx).title),
      content: Text(
        'منتظرين زيارتك في الورشة.',
        style: AppText.of(ctx).body,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('تمام'),
        ),
      ],
    ),
  );
}
