// بيانات الإشعارات: القوائم والبروفايدرز المشتركة.
// الشاشة في notifications_screen.dart، والصفوف في notifications_rows.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/account_repository.dart';
import '../../../data/realtime_db_tick.dart';

/// إشعارات المستخدم الحالي (RLS: صفوفه بس).
final myNotificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) async {
    ref.watch(realtimeTickProvider(DbTickKind.notifications));
  return ref.watch(accountRepositoryProvider).fetchNotifications();
});

/// عدد الإشعارات اللي لسه مقروءتش — للجرس.
///
/// رقم واحد بييجي من عدّ في السيرفر، مش من تحميل الصفوف: الجرس قاعد على
/// الشاشة الرئيسية طول الوقت، وكان بيسحب آخر ١٠٠ إشعار بكل حمولتها مع كل
/// تحديث عشان يطلّع الرقم ده. القايمة نفسها (`myNotificationsProvider`)
/// مابتتحمّلش غير لما شاشة الإشعارات تتفتح.
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((ref) async {
    ref.watch(realtimeTickProvider(DbTickKind.notifications));
  return ref.watch(accountRepositoryProvider).countUnreadNotifications();
});
